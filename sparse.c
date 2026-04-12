#define _POSIX_C_SOURCE 200809L // на всякий случай - я видел, что все так делают
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <string.h>
#include <getopt.h>
#include <errno.h>
#include <stdbool.h>
 
#define DEFAULT_BLOCK_SIZE 4096

 //положить программу
void die(const char *msg) {
    perror(msg);
    exit(EXIT_FAILURE);
}
 //проверка отдельного блока на нули
bool is_all_zeros(const char *buf, size_t len) {
    for (size_t i = 0; i < len; i++) {
        if (buf[i] != 0) return false;
    }
    return true;
}
 
int main(int argc, char *argv[]) {
    int opt;
    size_t block_size = DEFAULT_BLOCK_SIZE;
    // разбор опций и аргументов (опция всего одна, но цикл нужен для отлавливания неизвестных опций)
    while ((opt = getopt(argc, argv, "b:")) != -1) {
        switch (opt) {
            case 'b':
                block_size = (size_t)strtoul(optarg, NULL, 10);
                if (block_size == 0) {
                    fprintf(stderr, "Error: invalid block size\n");
                    exit(EXIT_FAILURE);
                }
                break;
            default:
                fprintf(stderr, "Usage: %s [-b block_size] [input_file] output_file\n", argv[0]);
                exit(EXIT_FAILURE);
        }
    }
 
    int in_fd = STDIN_FILENO;
    const char *in_path = NULL;
    const char *out_path = NULL;
    int remaining = argc - optind;  // сколько аргументов осталось после опций
 
    if (remaining == 1) {        //  stdin -> file
        out_path = argv[optind];
    } else if (remaining == 2) {     //file -> file
        in_path = argv[optind];
        out_path = argv[optind + 1];
    } else {
        fprintf(stderr, "Error: expected 1 or 2 positional arguments.\n");
        exit(EXIT_FAILURE);
    }
 
    if (in_path) {
        in_fd = open(in_path, O_RDONLY);
        if (in_fd == -1) die("open input");
    }
 
    int out_fd = open(out_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (out_fd == -1) die("open output");
 
    char *buf = malloc(block_size);
    if (!buf) die("malloc");
 
    ssize_t n;
    off_t total_size = 0;     //копим логический размер в байтах
 
    while ((n = read(in_fd, buf, block_size)) > 0) {
        if (is_all_zeros(buf, n)) {                         //скип нулевого блока
            if (lseek(out_fd, n, SEEK_CUR) == -1) die("lseek");
        } else {                                            //запись ненулевого блока
            if (write(out_fd, buf, n) != n) die("write");
        }
        total_size += n;
    }
    if (n == -1) die("read");
 
    if (ftruncate(out_fd, total_size) == -1) die("ftruncate"); //на случай,  если последние блоки были нулевыми, чтобы нулевой хвост не обрезался
 
    free(buf);
    if (in_fd != STDIN_FILENO) close(in_fd);  // насколько я понял, stdin закрывать нельзя
    close(out_fd);
    return 0;
}
