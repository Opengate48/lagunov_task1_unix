#!/bin/bash
set -e
 
FILE_A="fileA"
SIZE=$((4 * 1024 * 1024 + 1)) # 4194305 байт
 
# 1. Последовательная запись нулей гарантированно выделяет физические блоки на диске
dd if=/dev/zero of="$FILE_A" bs=4096 count=1024 status=none
dd if=/dev/zero of="$FILE_A" bs=1 count=1 seek=4194304 conv=notrunc status=none
 
# 2. Заменяем отдельные байты на единицы по ТЗ
printf '\x01' | dd of="$FILE_A" bs=1 seek=0 conv=notrunc status=none
printf '\x01' | dd of="$FILE_A" bs=1 seek=10000 conv=notrunc status=none
printf '\x01' | dd of="$FILE_A" bs=1 seek=$((SIZE - 1)) conv=notrunc status=none
 
echo "Файл $FILE_A успешно создан."
