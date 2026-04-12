#!/bin/bash
set -e
 
> result.txt           # создание или перезапись файла с логами результатов
 
log() {
    echo "$1" >> result.txt
}

make clean > /dev/null 2>&1		# см. Makefile; чистка результатов от прошлых запусков; глушим весь вывод
make > /dev/null 2>&1				# компиляция
log "Сборка прошла успешно."
log ""
 
log "--- ШАГ 1: Создание тестового файла A ---"
log "Ожидание: Логический размер 4194305 байт, полное выделение блоков на диске (~4 МБ)"
bash create_test_file.sh
log "Факт: $(stat -c 'размер=%s, блоков на диске=%b' fileA)"
log ""
 
log "--- ШАГ 2: Копирование A в B (sparse) ---"
log "Ожидание: Логический размер 4194305 байт, минимальное использование диска (дыры вместо нулей)"
./myprogram fileA fileB
log "Факт: $(stat -c 'размер=%s, блоков на диске=%b' fileB)"
log ""
 
log "--- ШАГ 3: Сжатие файлов A и B ---"
log "Ожидание: fileB.gz значительно меньше fileA.gz за счёт эффективного сжатия нулей"
gzip -c fileA > fileA.gz
gzip -c fileB > fileB.gz
log "Факт:"
log "	fileA.gz: $(stat -c '%s байт' fileA.gz)"
log "	fileB.gz: $(stat -c '%s байт' fileB.gz)"
log ""
 
log "--- ШАГ 4: Распаковка B.gz -> C (через stdin) ---"
log "Ожидание: fileC идентичен fileA по содержимому, разреженная структура восстановлена"
gzip -cd fileB.gz | ./myprogram fileC
log "Факт:"
log "	fileB: $(stat -c 'размер=%s, блоков на диске=%b' fileB)"
log "	fileB.gz: $(stat -c 'размер=%s, блоков на диске=%b' fileB.gz)"
log "	fileC: $(stat -c 'размер=%s, блоков на диске=%b' fileC)"
if diff -q fileA fileC > /dev/null 2>&1; then		# скрываем и ошибки, и вывод
    log "	fileA и fileC идентичны"
else
    log "	fileA и fileC РАЗЛИЧАЮТСЯ!"
fi
log ""
 
log "--- ШАГ 5: Копирование A в D (block_size=100) ---"
log "Ожидание: Логический размер 4194305 байт, использование диска может отличаться из-за малого размера блока"
./myprogram -b 100 fileA fileD
log "Факт: $(stat -c 'размер=%s, блоков на диске=%b' fileD)"
log ""
 
log "--- ШАГ 6: Итоговая сводка ---"
log ""
log "Файл               | Логический размер | Блоков на диске (x512)"
log "-------------------|-------------------|----------------------"
for f in fileA fileA.gz fileB fileB.gz fileC fileD; do
    if [ -f "$f" ]; then
        printf "%-18s | %17s | %s\n" "$f" "$(stat -c %s "$f")" "$(stat -c %b "$f")"
    fi
done >> result.txt
cat result.txt
log ""
log "=========================================="
log "  ТЕСТЫ ЗАВЕРШЕНЫ"
log "=========================================="
