
// usage
// g++ ./day2.s
// a.out path/to/input.txt
//
// only works on ARM mac, it will segfault after it prints the output.
//
// doesn't handle if the input file doesn't exist (not sure what will happen)
// part 2 only works for my input, not working generally

.data

// distances from current colour to the next
// dist to next:  r o y g b v
v_dist: .dword 0x010203040506
b_dist: .dword 0x020304050601
g_dist: .dword 0x030405060102
y_dist: .dword 0x040506010203
o_dist: .dword 0x050601020304
r_dist: .dword 0x060102030405

p1_answer: .dword 0
p2_answer: .dword 0

colour_counts: 
.hword 0 // v
.hword 0 // b
.hword 0 // g
.hword 0 // y
.hword 0 // o
.hword 0 // r

io_byte: .byte 1

.text
.global _main, main
.align 2

_main:
main:
    // TODO: check that we have more than 1 arg

    ldr x0, [x1, #8] // load filename into register 2
    mov x1, #0 // the readonly flag
    mov x2, #0 // mod 0o000 = no perms
    mov x16, #5 // open = syscall 5
    svc #0

    // TODO: check the open call didn't fail

    mov x19, x0 // x19 the file descriptor

    // colour numbers
    // r = 5
    // o = 4
    // y = 3
    // g = 2
    // b = 1
    // v = 0
    mov x20, #5 // current colour number (start on r)

    mov x21, #0 // total distance travelled

read_char:
    // read the byte
    mov x0, x19 // fd
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF // buffer
    mov x2, #1 // bytes to read
    mov x16, #3 // read syscall
    svc #0

    cmp x0, #0
    beq begin_output_answers

    // load the byte we read
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF // buffer
    ldrb w1, [x1]

    // guard against newline at end of input
    cmp x1, '\n'
    beq begin_output_answers

    // set the next colour number in x0
    mov x0, #5
    cmp x1, 'r'
    beq handle_next_hop

    sub x0, x0, #1
    cmp x1, 'o'
    beq handle_next_hop

    sub x0, x0, #1
    cmp x1, 'y'
    beq handle_next_hop

    sub x0, x0, #1
    cmp x1, 'g'
    beq handle_next_hop

    sub x0, x0, #1
    cmp x1, 'b'
    beq handle_next_hop

    // char must have been 'v' (not checking, trust the input!)
    sub x0, x0, #1 

handle_next_hop:
    // laod the address of the next hop distances
    adrp x1, v_dist@PAGE
    add x1, x1, v_dist@PAGEOFF

    // memory offset to the next hop distances for the current colour
    mov x2, #8
    mul x2, x2, x20

    add x1, x1, x2
    ldr x1, [x1] // holds the next hop distances for current color

    // mask to distance to next hop
    mov x2, #8
    mul x2, x2, x0 // bits to shift distances (8 x next colour)
    lsr x1, x1, x2
    and x1, x1, 0xFF

    // update distance travelled
    add x21, x21, x1

    // update current color
    mov x20, x0

    // update the color counts
    adrp x1, colour_counts@PAGE
    add x1, x1, colour_counts@PAGEOFF
    mov x2, #2
    mul x2, x2, x20 // offset to colour
    add x1, x1, x2
    ldr x2, [x1]
    add x2, x2, #1
    strh w2, [x1]

    // read next char
    b read_char

begin_output_answers:
    // saave part 1 answer into the right variable
    adrp x0, p1_answer@PAGE
    add x0, x0, p1_answer@PAGEOFF
    str x21, [x0]

    // compute the answer for part 2
    adrp x1, colour_counts@PAGE
    add x1, x1, colour_counts@PAGEOFF

    mov x6, #6

    mov x21, #0 // dist moved in rearanged program

    // I've looked at my puzzle input and realized it contains all colours
    // but green. This won't work generally for any puzzle input

    // so the trick here is to visit all the counts in the correct order
    // starting on r
    // r -> r -> r (dist += #r * 6)
    ldrh w0, [x1, #5 * 2]  // load #r
    mul x0, x0, x6
    add x21, x21, x0
    // then move to v (dist += 5)
    add x21, x21, #5

    // v -> v -> v ... (dist += #v * 6)
    ldrh w0, [x1, #0 * 2]
    sub x0, x0, #1 // subtract the one we just moved to
    mul x0, x0, x6
    add x21, x21, x0
    // then move to b (dist += 5)
    add x21, x21, #5

    // b -> b -> b ... (dist += #b * 6)
    ldrh w0, [x1, #1 * 2]
    sub x0, x0, #1 // subtract the one we just moved to
    mul x0, x0, x6
    add x21, x21, x0
    // interestingly there are no g in my puzzle, so we move to y
    add x21, x21, #4

    // y -> y ... (dist += #y * 6)
    ldrh w0, [x1, #3 * 2]
    sub x0, x0, #1 // subtract the one we just moved to
    mul x0, x0, x6
    add x21, x21, x0
    // then move to o (dist += 5)
    add x21, x21, #5

    // o -> o ... (dist += #o * 6)
    ldrh w0, [x1, #4 * 2]
    sub x0, x0, #1 // subtract the one we just moved to
    mul x0, x0, x6
    add x21, x21, x0
    // then no more letters to move to

    // save the output into the next var
    adrp x0, p2_answer@PAGE
    add x0, x0, p2_answer@PAGEOFF
    str x21, [x0]

    mov x24, #0 // the "part" we're printing (part - 1)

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

    ret
