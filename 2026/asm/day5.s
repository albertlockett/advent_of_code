// usage
// g++ ./day4.s
// a.out path/to/input.txt

.data

// space for encoded instructions
//
// encoding scheme:
// [0x00, <num 1>, <num 2>, <opcode>]
//
// opcodes:
// 0 = append
// 1 = mul
// 2 = div
// 3 = replace
// 4 = oct
// 5 = bksp
buttons: .space 4 * 16

io_byte: .byte 1

.text
.global _main, main
.align 2

_main:
main:
    // read input
    // TODO: check if we have more than one arg
    ldr x0, [x1, #8] // file name
    mov x1, #0 // reaonly
    mov x2, #0 // mode 000
    mov x16, #5 // open syscall
    svc #0
    // TODO: check we actualld found the input file
    mov x19, x0 // save fd in x19

read_input:
    mov x6, #8 // offset within cur instruction
    mov x7, #0 // button instruction offset
    mov x5, #0 // curr instruction

read_char:

    // read the byte
    mov x0, x19 // fd
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF // buffer
    mov x2, #1 // bytes to read
    mov x16, #3 // read syscall
    svc #0

    cmp x0, #0
    beq find_combos

    // load the byte we read
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF
    ldrb w0, [x1]

    cmp x0, ']' // end of instruction
    beq read_next_inst

    cmp x0, '*'
    beq read_mul_inst

    cmp x0, '/'
    beq read_div_inst

    cmp x0, '>'
    beq read_replace_inst

    cmp x0, 'o'
    beq read_oct_inst

    cmp x0, 'b'
    beq read_bskp_inst

    cmp x0, '0'
    cset x1, ge
    cmp x0, '9'
    cset x2, le
    and x1, x1, x2
    cmp x1, #0
    bne read_num

    b read_char

read_num:
    // x0 should contain the ascii digit we just read
    sub x0, x0, '0'
    // shift the ascii digit to the correct position
    lsl x0, x0, x6
    // set the instruction number
    add x5, x5, x0
    // incr inst number offset
    add x6, x6, #8

    b read_char

read_mul_inst:
    add x5, x5, #1
    b read_char

read_div_inst:
    add x5, x5, #1
    b read_char

read_replace_inst:
    add x5, x5, #4
    b read_char

read_oct_inst:
    add x5, x5, #4
    b read_char

read_bskp_inst:
    add x5, x5, #5
    b read_char

read_next_inst:
    // store button instructoin
    adrp x1, buttons@PAGE
    add x1, x1, buttons@PAGEOFF
    str w5, [x1, x7]

    // advance buttons offset
    add x7, x7, #4

    // reset instruction number offset
    mov x6, #8

    // reset curr instruction
    mov x5, #0

    b read_char

find_combos:
    ret
