#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Small native binary: demonstrate a threshold-based alert and its recovery. */
int main(int argc, char **argv) {
    if (argc != 2 || argv[1][0] == '\0') {
        fputs("usage: pi-health FREE_PERCENT (0..100)\n", stderr);
        return 2;
    }
    char *end = NULL;
    errno = 0;
    long free_percent = strtol(argv[1], &end, 10);
    if (errno || *end != '\0' || free_percent < 0 || free_percent > 100) {
        fputs("invalid percentage\n", stderr);
        return 2;
    }
    if (free_percent < 10) {
        puts("ALERT: disk free below 10%");
        return 1;
    }
    puts("OK: disk free at least 10%");
    return 0;
}
