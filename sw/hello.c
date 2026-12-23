// Baseline Technologies - Versal VMK180 Starter
#include "platform.h"
#include "xil_printf.h"

int main(void)
{
    init_platform();
    xil_printf("Hello World from VMK180 | Cortex-A72 core 0\r\n");
    cleanup_platform();
    return 0;
}
