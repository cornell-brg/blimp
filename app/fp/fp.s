.section .text
.globl main

main:
    # x10 = 3.0f (0x40400000)
    lui   x10, 0x40400

    # x11 = 2.0f (0x40000000)
    lui   x11, 0x40000

    # Move integer bit patterns to FP registers
    fmv.w.x  ft0, x10      # ft0 = 3.0
    fmv.w.x  ft1, x11      # ft1 = 2.0

    # Floating point add: 3.0 + 2.0 = 5.0
    fadd.s   ft2, ft0, ft1  # ft2 = 5.0

    # Floating point multiply: 5.0 * 2.0 = 10.0
    fmul.s   ft3, ft2, ft1  # ft3 = 10.0

    # Floating point divide: 10.0 / 2.0 = 5.0
    fdiv.s   ft4, ft3, ft1  # ft4 = 5.0

    # Convert result to int for return value
    fcvt.w.s x10, ft4       # x10 = 5

    # SQRT
    lui      x12, 0x41100   # x12 = 0x41100000, the bits for 9.0
    fmv.w.x  ft5, x12      # ft5 = 9.0
    fsqrt.s  ft6, ft5      # ft6 = sqrt(9.0) = 3.0

    fmv.x.w  x12, ft6      # Trace should show 0x40400000 -> R[12]
    fcvt.w.s x10, ft6      # Convert 3.0 to the integer 3 for the return value
    # ENDSQRT
    ret
