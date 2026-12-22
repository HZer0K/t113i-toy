#define _GNU_SOURCE
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <jpeglib.h>
#include <linux/fb.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdint.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>
#include <unistd.h>

#define FB_DEV "/dev/fb0"
#define JPEG_QUALITY 70

static int fb_fd = -1;
static volatile unsigned char *fb_mem = NULL;
static size_t fb_maplen = 0;
static struct fb_var_screeninfo vinfo;
static struct fb_fix_screeninfo finfo;
static unsigned char *rgb_buf = NULL;
static int grab_w = 0, grab_h = 0;

static unsigned char cvt_ch(unsigned v, const struct fb_bitfield *b) {
    if (b->length == 0 || b->length > 31) return 0;
    v = (v >> b->offset) & ((1u << b->length) - 1u);
    if (b->length >= 8) return (unsigned char)(v >> (b->length - 8));
    return (unsigned char)(v << (8 - b->length));
}

static int fb_open(void) {
    struct fb_var_screeninfo vi;
    struct fb_bitfield r, g, b;

    fb_fd = open(FB_DEV, O_RDWR | O_CLOEXEC);
    if (fb_fd < 0) fb_fd = open(FB_DEV, O_RDONLY | O_CLOEXEC);
    if (fb_fd < 0) { perror("open " FB_DEV); return -1; }

    memset(&vi, 0, sizeof(vi));
    memset(&finfo, 0, sizeof(finfo));
    if (ioctl(fb_fd, FBIOGET_VSCREENINFO, &vi) < 0) { perror("FBIOGET_VSCREENINFO"); return -1; }
    if (ioctl(fb_fd, FBIOGET_FSCREENINFO, &finfo) < 0) { perror("FBIOGET_FSCREENINFO"); return -1; }
    vinfo = vi;

    fprintf(stderr, "fb: %ux%u v%d bpp=%u stride=%u smem=%u\n",
            vi.xres, vi.yres, vi.yres_virtual, vi.bits_per_pixel,
            finfo.line_length, finfo.smem_len);

    if (vi.xres == 0 || vi.yres == 0 || vi.xres > 4096 || vi.yres > 4096) {
        fprintf(stderr, "bad fb resolution\n");
        return -1;
    }
    if (vi.bits_per_pixel != 16 && vi.bits_per_pixel != 24 && vi.bits_per_pixel != 32) {
        fprintf(stderr, "unsupported bpp %u\n", vi.bits_per_pixel);
        return -1;
    }

    fb_maplen = finfo.smem_len;
    if (fb_maplen == 0) {
        unsigned long ll = finfo.line_length ? finfo.line_length :
                           (unsigned long)vi.xres * (vi.bits_per_pixel / 8);
        fb_maplen = ll * (vi.yres_virtual ? vi.yres_virtual : vi.yres);
    }
    fb_mem = mmap(NULL, fb_maplen, PROT_READ, MAP_SHARED, fb_fd, 0);
    if (fb_mem == MAP_FAILED) { perror("mmap fb"); fb_mem = NULL; return -1; }

    rgb_buf = malloc((size_t)vi.xres * vi.yres * 3);
    if (!rgb_buf) { perror("malloc rgb"); return -1; }

    r = vi.red; g = vi.green; b = vi.blue;
    if (r.length == 0 && g.length == 0 && b.length == 0) {
        if (vi.bits_per_pixel == 32) {
            b.offset = 0; b.length = 8;
            g.offset = 8; g.length = 8;
            r.offset = 16; r.length = 8;
        } else if (vi.bits_per_pixel == 16) {
            b.offset = 0; b.length = 5;
            g.offset = 5; g.length = 6;
            r.offset = 11; r.length = 5;
        } else {
            b.offset = 0; b.length = 8;
            g.offset = 8; g.length = 8;
            r.offset = 16; r.length = 8;
        }
        fprintf(stderr, "fb: no channel info, using fallback layout\n");
    }
    fprintf(stderr, "fb: R(%u,%u) G(%u,%u) B(%u,%u)\n",
            r.offset, r.length, g.offset, g.length, b.offset, b.length);
    return 0;
}

/* Copy the visible framebuffer area into rgb_buf as packed RGB888.
 * Returns 0 on success and sets grab_w/grab_h. */
static int fb_grab(void) {
    struct fb_var_screeninfo vi;
    struct fb_bitfield r, g, b;
    unsigned line, xres, yres, bpp;
    unsigned long yoff, xoff;
    unsigned char *dst;
    unsigned y;

    if (ioctl(fb_fd, FBIOGET_VSCREENINFO, &vi) < 0) vi = vinfo;
    r = vi.red; g = vi.green; b = vi.blue;
    if (r.length == 0 && g.length == 0 && b.length == 0) {
        if (vi.bits_per_pixel == 32) {
            b.offset = 0; b.length = 8;
            g.offset = 8; g.length = 8;
            r.offset = 16; r.length = 8;
        } else if (vi.bits_per_pixel == 16) {
            b.offset = 0; b.length = 5;
            g.offset = 5; g.length = 6;
            r.offset = 11; r.length = 5;
        } else {
            b.offset = 0; b.length = 8;
            g.offset = 8; g.length = 8;
            r.offset = 16; r.length = 8;
        }
    }

    xres = vi.xres; yres = vi.yres; bpp = vi.bits_per_pixel;
    line = finfo.line_length ? finfo.line_length : xres * (bpp / 8);
    yoff = vi.yoffset; xoff = vi.xoffset;

    if (xres > 4096 || yres > 4096 || line == 0) return -1;
    if ((size_t)((yoff + yres) * line) > fb_maplen) return -1;

    grab_w = (int)xres;
    grab_h = (int)yres;
    dst = rgb_buf;

    for (y = 0; y < yres; y++) {
        const unsigned char *src = (const unsigned char *)fb_mem + (yoff + y) * line;
        unsigned x;
        if (bpp == 32) {
            const uint32_t *p = (const uint32_t *)src;
            for (x = 0; x < xres; x++) {
                uint32_t v = p[x + xoff];
                dst[0] = cvt_ch(v, &r);
                dst[1] = cvt_ch(v, &g);
                dst[2] = cvt_ch(v, &b);
                dst += 3;
            }
        } else if (bpp == 16) {
            const uint16_t *p = (const uint16_t *)src;
            for (x = 0; x < xres; x++) {
                uint16_t v = p[x + xoff];
                dst[0] = cvt_ch(v, &r);
                dst[1] = cvt_ch(v, &g);
                dst[2] = cvt_ch(v, &b);
                dst += 3;
            }
        } else { /* 24bpp little-endian BGRX */
            for (x = 0; x < xres; x++) {
                const unsigned char *p = src + (x + xoff) * 3;
                uint32_t v = p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16);
                dst[0] = cvt_ch(v, &r);
                dst[1] = cvt_ch(v, &g);
                dst[2] = cvt_ch(v, &b);
                dst += 3;
            }
        }
    }
    return 0;
}

static unsigned char *jpeg_encode(const unsigned char *rgb, int w, int h, unsigned long *outlen) {
    struct jpeg_compress_struct cinfo;
    struct jpeg_error_mgr jerr;
    unsigned char *out = NULL;
    unsigned long outsz = 0;

    cinfo.err = jpeg_std_error(&jerr);
    jpeg_create_compress(&cinfo);
    jpeg_mem_dest(&cinfo, &out, &outsz);
    cinfo.image_width = (JDIMENSION)w;
    cinfo.image_height = (JDIMENSION)h;
    cinfo.input_components = 3;
    cinfo.in_color_space = JCS_RGB;
    jpeg_set_defaults(&cinfo);
    jpeg_set_quality(&cinfo, JPEG_QUALITY, TRUE);
    cinfo.dct_method = JDCT_IFAST;
    jpeg_start_compress(&cinfo, TRUE);
    while (cinfo.next_scanline < cinfo.image_height) {
        JSAMPROW row = (JSAMPROW)(rgb + (size_t)cinfo.next_scanline * w * 3);
        jpeg_write_scanlines(&cinfo, &row, 1);
    }
    jpeg_finish_compress(&cinfo);
    jpeg_destroy_compress(&cinfo);
    *outlen = outsz;
    return out;
}

static int send_all(int fd, const void *buf, size_t len) {
    const char *p = buf;
    while (len > 0) {
        ssize_t n = send(fd, p, len, MSG_NOSIGNAL);
        if (n < 0) { if (errno == EINTR) continue; return -1; }
        if (n == 0) return -1;
        p += n; len -= (size_t)n;
    }
    return 0;
}

static const char PAGE[] =
"<!doctype html><html><head><meta charset=\"utf-8\">"
"<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">"
"<title>T113i 屏幕镜像</title>"
"<style>html,body{margin:0;height:100%;background:#000;overflow:hidden;}"
"#s{width:100vw;height:100vh;object-fit:contain;display:block;}"
"#err{position:fixed;left:0;right:0;top:0;color:#ffb020;font:14px sans-serif;"
"padding:6px 10px;background:rgba(0,0,0,.6);display:none;}</style></head>"
"<body><img id=\"s\" src=\"/stream\" alt=\"T113i screen\">"
"<div id=\"err\">正在连接板子画面…</div>"
"<script>"
"var s=document.getElementById('s'),e=document.getElementById('err');"
"setTimeout(function(){if(!s.naturalWidth)e.style.display='block';},1500);"
"s.onload=function(){e.style.display='none';};"
"s.onerror=function(){e.style.display='block';"
"setTimeout(function(){s.src='/stream?'+Date.now();},1000);};"
"</script></body></html>";

static void send_html(int fd) {
    char hdr[256];
    int n = snprintf(hdr, sizeof(hdr),
        "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\n"
        "Content-Length: %zu\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n",
        sizeof(PAGE) - 1);
    if (send_all(fd, hdr, (size_t)n) < 0) return;
    send_all(fd, PAGE, sizeof(PAGE) - 1);
}

static void send_snapshot(int fd) {
    unsigned long jl = 0;
    unsigned char *j;
    char hdr[256];
    int n;

    if (fb_grab() < 0) { const char *r = "HTTP/1.1 503 Service Unavailable\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"; send_all(fd, r, strlen(r)); return; }
    j = jpeg_encode(rgb_buf, grab_w, grab_h, &jl);
    if (!j) { const char *r = "HTTP/1.1 500 Internal Server Error\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"; send_all(fd, r, strlen(r)); return; }
    n = snprintf(hdr, sizeof(hdr),
        "HTTP/1.1 200 OK\r\nContent-Type: image/jpeg\r\n"
        "Content-Length: %lu\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n", jl);
    if (send_all(fd, hdr, (size_t)n) == 0)
        send_all(fd, j, jl);
    free(j);
}

static void send_stream(int fd) {
    static const char hdr[] =
        "HTTP/1.1 200 OK\r\n"
        "Content-Type: multipart/x-mixed-replace; boundary=frame\r\n"
        "Cache-Control: no-store\r\nPragma: no-cache\r\nConnection: close\r\n\r\n";
    char ph[160];

    if (send_all(fd, hdr, sizeof(hdr) - 1) < 0) return;
    for (;;) {
        unsigned long jl = 0;
        unsigned char *j;
        int n, ok;

        if (fb_grab() < 0) { usleep(500000); continue; }
        j = jpeg_encode(rgb_buf, grab_w, grab_h, &jl);
        if (!j) break;
        n = snprintf(ph, sizeof(ph), "--frame\r\nContent-Type: image/jpeg\r\nContent-Length: %lu\r\n\r\n", jl);
        ok = (send_all(fd, ph, (size_t)n) == 0);
        if (ok) ok = (send_all(fd, j, jl) == 0);
        if (ok) ok = (send_all(fd, "\r\n", 2) == 0);
        free(j);
        if (!ok) break;
        usleep(120000);
    }
}

static void handle_client(int fd) {
    struct timeval tv;
    char req[2048];
    ssize_t n;
    char path[256];

    tv.tv_sec = 3; tv.tv_usec = 0;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));

    n = recv(fd, req, sizeof(req) - 1, 0);
    if (n <= 0) return;
    req[n] = 0;
    path[0] = 0;
    if (sscanf(req, "GET %255s", path) != 1) {
        const char *r = "HTTP/1.1 400 Bad Request\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
        send_all(fd, r, strlen(r));
        return;
    }
    if (strncmp(path, "/stream", 7) == 0) {
        send_stream(fd);
    } else if (strncmp(path, "/frame", 6) == 0 || strncmp(path, "/snapshot", 9) == 0) {
        send_snapshot(fd);
    } else if (strncmp(path, "/favicon.ico", 12) == 0) {
        const char *r = "HTTP/1.1 204 No Content\r\nContent-Length: 0\r\nConnection: close\r\n\r\n";
        send_all(fd, r, strlen(r));
    } else if (path[0] == '/' && (path[1] == 0 || path[1] == '?')) {
        send_html(fd);
    } else {
        const char *r = "HTTP/1.1 404 Not Found\r\nContent-Type: text/plain\r\nContent-Length: 9\r\nConnection: close\r\n\r\nnot found";
        send_all(fd, r, strlen(r));
    }
}

int main(int argc, char **argv) {
    int port = 8080;
    int srv, one = 1;
    struct sockaddr_in addr;

    if (argc > 1) port = atoi(argv[1]);
    if (port <= 0 || port > 65535) port = 8080;

    if (fb_open() < 0) {
        fprintf(stderr, "fbcast: cannot open framebuffer\n");
        return 1;
    }

    signal(SIGPIPE, SIG_IGN);
    signal(SIGCHLD, SIG_IGN);

    srv = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (srv < 0) { perror("socket"); return 1; }
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));

    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_ANY);
    addr.sin_port = htons((uint16_t)port);
    if (bind(srv, (struct sockaddr *)&addr, sizeof(addr)) < 0) { perror("bind"); return 1; }
    if (listen(srv, 16) < 0) { perror("listen"); return 1; }

    fprintf(stderr, "fbcast listening on port %d\n", port);

    for (;;) {
        int c = accept(srv, NULL, NULL);
        pid_t pid;
        if (c < 0) { if (errno == EINTR) continue; perror("accept"); break; }
        pid = fork();
        if (pid == 0) {
            close(srv);
            handle_client(c);
            close(c);
            _exit(0);
        }
        close(c);
    }
    return 0;
}
