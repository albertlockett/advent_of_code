
// usage
// g++ ./day3.s
// a.out path/to/input.txt
//
// only works on ARM mac, it will segfault after it prints the output.
//
// TODO: part 2


.data

// Humongous grid with fixed max line length... needed cause I'm too lazy and
// bad at asm to implement a bunch of bounds checks while looking for squares.
// As we're checking for squares, we'll be in a position where we want to check
// if the square, with it's top left corner in some position and of some size 
// is a "square" (e.g. has "trees") on all the corners basically I don't want 
// to implement a bunch of complicated bounds checking stuff, so it's 
// implemented as "just go look at the offsets of the corners", but when we
// add the offsets if we're near an edge, it could wrap onto the next row or
// read off the end of the grid - so to avoid that we create a humongous grid
// with a ton of padding around every row and a ton of padding after.
.equ max_line_len, 300
.equ virtual_line_len, 2 * max_line_len
grid: .space virtual_line_len * virtual_line_len + virtual_line_len

.align 3

p1_answer: .dword 0
p2_answer: .dword 0

io_byte: .byte 1

.text
.global _main, main
.align 2

_main:
main:
    // TODO: check that we have more than one arg
    ldr x0, [x1, #8] // load filename into register 2
    mov x1, #0 // the readonly flag
    mov x2, #0 // mod 0o000 = no perms
    mov x16, #5 // open = syscall 5
    svc #0

    // TODO: check the open call didn't fail

    mov x19, x0 // x19 the file descriptor

    // x20 will contain the address of the next location in the grid
    adrp x20, grid@PAGE
    add x20, x20, grid@PAGEOFF

    mov x21, #0 // this is the line number

read_char:
    // read the byte
    mov x0, x19 // fd
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF // buffer
    mov x2, #1 // bytes to read
    mov x16, #3 // read syscall
    svc #0

    cmp x0, #0
    beq find_squares

    // load the byte we read
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF // buffer
    ldrb w1, [x1]

    // guard against newline at end of input
    cmp x1, '\n'
    beq incr_row_read

    cmp x1, '#'
    bne read_char_cont

    // write the 'tree' to the grid
    mov x1, #1
    strb w1, [x20]

read_char_cont:
    add x20, x20, #1 // increment the address of the next thing we write to
    b read_char

incr_row_read:
    // increment grid address for next line
    adrp x20, grid@PAGE
    add x20, x20, grid@PAGEOFF

    add x21, x21, #1

    mov x0, virtual_line_len
    mul x0, x0, x21
    add x20, x20, x0

    b read_char

find_squares:
    adrp x20, grid@PAGE
    add x20, x20, grid@PAGEOFF

    // global offset of top left
    mov x6, #0

    // top left
    mov x10, #0 // col
    mov x11, #0 // row

    // square size
    mov x7, #1 

    // count squares
    mov x8, #0

find_is_square:
    // check if the top left is a tree
    mov x0, x6
    ldrb w3, [x20, x0]
    cmp x3, #0
    beq find_next_square

    // check if top right is an tree
    add x0, x0, x7
    ldrb w3, [x20, x0]
    cmp x3, #0
    beq find_next_square

    // check if bottom left is a tree
    mov x0, x6
    mov x1, x7
    mov x2, virtual_line_len
    mul x1, x1, x2 // square size * line num
    add x0, x0, x1
    ldrb w3, [x20, x0]
    cmp x3, #0
    beq find_next_square

    // check if bottom right is a tree
    add x0, x0, x7
    ldrb w3, [x20, x0]
    cmp x3, #0
    beq find_next_square

    // increment square count
    add x8, x8, #1

find_next_square:
    cmp x7, max_line_len
    beq find_incr_top_left
    // update square size
    add x7, x7, #1
    b find_is_square

find_incr_top_left:
    // reset square size
    mov x7, #1

    // increase column
    add x10, x10, #1

    // if we've reached end of line, incr row
    cmp x10, max_line_len
    beq find_incr_top_left_row

    // increase the position
    add x6, x6, 1
    b find_is_square

find_incr_top_left_row:
    // check if we've reached end of grid
    add x11, x11, #1
    cmp x11, max_line_len
    beq before_output_answers 

    // reset the column
    mov x10, #0

    // move top-left cursor to start of next row
    add x6, x6, max_line_len
    b find_is_square

before_output_answers:
    adrp x1, p1_answer@PAGE
    add x1, x1, p1_answer@PAGEOFF
    str x8, [x1]

    // TODO: set part 2 answer

    // set the "which part" to print flag
    mov x24, #0

// same output answers routine copied from day 1
output_answers:
    cmp x24, #1
    b.gt done
    mov x0, #8
    mul x0, x0, x24 // addr offset to answer part
    add x24, x24, 1

    adrp x1, p1_answer@PAGE
    add x1, x1, p1_answer@PAGEOFF
    add x1, x1, x0 // add offset to answer for part

    ldr x21, [x1] // x21 holds the answer for the part 1 or 2

// this is the same scuffed "print output" routine copied from day 1
// eventually we should fix the bug in it
output_answer:
    // find out how many powers of 10s (e.g. how many digits we gonna output)
    mov x1, #1
    mov x2, x21
    mov x3, #10

    digit_count_next:
    udiv x2, x2, x3
    cmp x2, #0
    beq count_digit_done
    add x1, x1, #1
    b digit_count_next

    count_digit_done:
    mov x22, x1 // x22 = number of digits, gets decremented each time we print a digit

    // now we gonna print the digits
    print_digit:
    // this loop actually prints all but the last digit ...
    // (bug for last digit somewhere, not bothering to find it)
    cmp x22, 2 
    b.lt print_done

    sub x22, x22, #1 // decr digit

    // create 10^digit (in x3)
    mov x1, x22
    mov x5, #10
    mov x3, #1
    mov x4, x1
    pow10_loop:
      mul x3, x3, x5
      sub x4, x4, 1
      cmp x4, #0
      b.gt pow10_loop

    udiv x2, x21, x3 // sum / 10^digit

    mul x3, x2, x3
    sub x21, x21, x3 // subtract 10^digit * digit or whatever

    and x2, x2, 0xFF // convert to one digit
    add x2, x2, 0x30 // add ascii '0'

    adrp x4, io_byte@PAGE
    add x4, x4, io_byte@PAGEOFF
    strb w2, [x4]

    // write the byte
    mov x0, #0 // stdout
    mov x1, x4 // io_byte
    mov x3, #1 // write 1 byte
    mov x16, #4
    svc #0

    b print_digit

// print newline and the last digit
//
// some bug above for last digit in the loop that prints the other digits, so print here
print_done:
    // print the final digit
    mov x2, x21
    add x2, x2, 0x30 // add ascii '0'
    adrp x4, io_byte@PAGE
    add x4, x4, io_byte@PAGEOFF
    strb w2, [x4]

    // write the byte
    mov x0, #0 // stdout
    mov x1, x4 // io_byte
    mov x3, #1 // write 1 byte
    mov x16, #4
    svc #0

    mov x2, '\n'
    adrp x4, io_byte@PAGE
    add x4, x4, io_byte@PAGEOFF
    strb w2, [x4]

    // write the byte
    mov x0, #0 // stdout
    mov x1, x4 // io_byte
    mov x3, #1 // write 1 byte
    mov x16, #4
    svc #0

    b output_answers 

  
done:
    // part 1 366 expected
    ret
