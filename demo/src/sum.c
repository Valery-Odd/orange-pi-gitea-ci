#include <errno.h>
#include <stdio.h>
#include <stdlib.h>

/* Сумма чисел от 1 до n (не больше 1000000). */
int main(int argc, char **argv) {
    if (argc != 2 || argv[1][0] == '\0') {
        fputs("Использование: sum ЧИСЛО (0..1000000)\n", stderr);
        return 2;
    }

    for (const char *p = argv[1]; *p; p++) {
        if (*p < '0' || *p > '9') {
            fputs("Неверное число\n", stderr);
            return 2;
        }
    }

    char *end;
    errno = 0;
    long n = strtol(argv[1], &end, 10);
    if (errno || *end != '\0' || n < 0 || n > 1000000) {
        fputs("Неверное число\n", stderr);
        return 2;
    }

    long long sum = 0;
    for (long i = 1; i <= n; i++) {
        sum += i;
    }
    printf("%lld\n", sum);
    return 0;
}
