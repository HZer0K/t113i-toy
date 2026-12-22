#!/bin/bash
grep -n -E "uart2|2500800|PB0|PB1|ttyS2|uart3" /tmp/bd2.txt | head -30
echo "=== uart2 node block ==="
L=$(grep -n "serial@2500800" /tmp/bd2.txt | cut -d: -f1 | head -1)
[ -n "$L" ] && sed -n "${L},$((L+20))p" /tmp/bd2.txt
echo "=== led gpio / keys ==="
grep -n -iE "led|gpio-keys|gpio_keys" /tmp/bd2.txt | head -20
