@echo off
rem 打开 T113 开发工作区（VS Code + Remote-WSL Ubuntu-24.04）
rem 如已在 WSL 终端内，也可执行: code /home/hxk/project/T113/t113-dev.code-workspace
code --remote wsl+Ubuntu-24.04 /home/hxk/project/T113/t113-dev.code-workspace
