#include <stdio.h>
#include <stdint.h>
#include "system.h"
#include "io.h"
#include "test_image_000.h"

#define REG_CTRL        0
#define REG_STATUS      1
#define REG_IMG_ADDR    2
#define REG_IMG_DATA    3
#define REG_CYCLE_COUNT 4
#define REG_PRED_CLASS  5
#define REG_LOGIT_ADDR  6
#define REG_LOGIT_DATA  7

static const char *CLASS_NAMES[7] = {
    "Rp 1.000", "Rp 2.000", "Rp 5.000", "Rp 10.000",
    "Rp 20.000", "Rp 50.000", "Rp 100.000"
};

int main(void) {
    printf("=== RupiahTinyCNN Nios-V SoC ===\n");

    // Reset alamat tulis gambar ke 0 lalu kirim 3072 piksel
    IOWR(CNN_AVALON_IP_0_BASE, REG_IMG_ADDR, 0);
    for (int i = 0; i < 3072; i++) {
        IOWR(CNN_AVALON_IP_0_BASE, REG_IMG_DATA, TEST_IMG_000[i]);
    }

    // Mulai inferensi CNN
    IOWR(CNN_AVALON_IP_0_BASE, REG_CTRL, 1);

    // Tunggu bit done_latch (bit 1) pada REG_STATUS
    uint32_t status = 0;
    do {
        status = IORD(CNN_AVALON_IP_0_BASE, REG_STATUS);
    } while ((status & 0x2) == 0);

    uint32_t cycles = IORD(CNN_AVALON_IP_0_BASE, REG_CYCLE_COUNT);
    uint32_t pred   = IORD(CNN_AVALON_IP_0_BASE, REG_PRED_CLASS) & 0x7;

    printf("Status     : 0x%08lx\n", (unsigned long)status);
    printf("Cycles     : %lu\n", (unsigned long)cycles);
    printf("Prediction : class %lu (%s)\n", (unsigned long)pred,
           (pred < 7) ? CLASS_NAMES[pred] : "UNKNOWN");

    for (int c = 0; c < 7; c++) {
        IOWR(CNN_AVALON_IP_0_BASE, REG_LOGIT_ADDR, c);
        int32_t logit = (int32_t)IORD(CNN_AVALON_IP_0_BASE, REG_LOGIT_DATA);
        printf("  Logit[%d] = %ld\n", c, (long)logit);
    }

    while (1) { }
    return 0;
}
