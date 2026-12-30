/* Type your code here, or load an example. */
// RAM : base address 0x1000_0000
// GPO : base address 0x2000_0000
// GPI : base address 0x2000_1000

int main(void) {

    volatile unsigned int *gpo_ddr =
        (volatile unsigned int *)0x20000000u;
    volatile unsigned int *gpo_odr =
        (volatile unsigned int *)0x20000004u;

    *gpo_ddr = 0xff;
    *gpo_odr = 0xa5;

    while(1);   // halt

    return 0;
}