
// usage
// g++ ./day1.s
// a.out path/to/input.txt
//
// if you pass it a file that doesn't exist, or don't pass the path arg, no idea
// what will happen.
//
// only works on arm mac
//
// I'm not preserving any of the non-volatile registers so this will segfault
// after it prints the output
//
// TODO: part 2
// 

.data

counts: .space 1024, 0 // zerod bytes, this where we cound numbers what was found
p1_answer: .dword 0
p2_answer: .dword 0

// this is the storage for the byte we read from the input file
// we will read the bytes one at a time
io_byte: .space 6

.text
.global _main, main

// align the text on a 4 (2^2) byte boundary or ARM CPU will barf
.align 2

_main:
main:
    // try to get the first argument into some register which should be the input file name

    // TODO: need to check that we have at least two args (e.g. x0 > 1)

    // file name into register 2 (value of first arg)
    ldr x0, [x1, #8]

    mov x1, #0 // the readonly flag

    // the mode flags
    // https://en.wikipedia.org/wiki/File-system_permissions#Octal_notation
    mov x2, #0 // the "mode" flag - 0o000 no permissions

    // re: syscall numbers
    // https://github.com/rewired-gh/macos-system-call-table/blob/main/arm64-system-calls.md
    mov x16, #5 // open syscall is #5
    svc #0 // make syscall

    // allegedly if x0 is not -1, it contains the file descriptor
    // https://en.wikipedia.org/wiki/Open_(system_call)#C_library_POSIX_definition
    // TODO: oops, looks like it actually sets 5 in reg 0 and sets the carry flag if open fails?

    // keep the file descriptor in x19
    mov x19, x0

read_num:

    // this gonna be the number we readin
    mov x20, #0

read_char:
    // move the file descriptor into x0
    mov x0, x19

    // load the address of the byte we gonna read into into x1
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF

    // we gonna read 1 byte
    mov x2, #1

    mov x16, #3 // read syscall is 3
    svc #0 // make syscall

    // TODO: handle case where the read fails?
    // Looks like macos sets the carry flag and has 9 in reg 0

    cmp x0, #0
    beq find_biggests

    // get our char what we just read
    adrp x1, io_byte@PAGE
    add x1, x1, io_byte@PAGEOFF
    ldr x1, [x1]

    cmp x1, '\n'
    beq handle_char_found

    // we found a new digit, so times our current num by 10
    mov x0, #10
    mul x20, x20, x0

    // add found digit to current number
    sub x1, x1, 0x30 // ascii '0'
    add x20, x20, x1
    b read_char

handle_char_found:
    // load the address of our data
    adrp x1, counts@PAGE
    add x1, x1, counts@PAGEOFF
    add x1, x1, x20

    // load the count and increment it
    ldrb w0, [x1]
    add w0, w0, 1

    strb w0, [x1]


    b read_num

// find the biggest three numbers
find_biggests:
    mov w0, #0 // first max number
    mov w1, #0 // first max count
    mov w2, #0 // second max number
    mov w3, #0 // second max count
    mov w4, #0 // second max count
    mov w5, #0 // third max count

    // x6 = addr of counts
    adrp x6, counts@PAGE
    add x6, x6, counts@PAGEOFF

    mov x7, #0 // index into array of counts

biggest_next:
    // load the next count
    add x8, x6, x7
    ldrb w8, [x8]

    cmp w8, w1
    b.lt biggest_second
    // this count is biggest
    // shift 1st->2nd, 2nd->3rd
    mov w4, w2
    mov w5, w3
    mov w2, w0
    mov w3, w1
    // set new biggest
    mov w0, w7
    mov w1, w8

    b biggest_cont 

biggest_second:
    cmp w8, w3
    b.lt biggest_third
    // this count is the second biggest
    // shift 2nd -> 3rd
    mov w4, w2
    mov w5, w3

    // set new second biggest
    mov w2, w7
    mov w3, w8

    b biggest_cont

biggest_third:
    cmp w8, w5
    b.lt biggest_cont
    // this count is the third biggest
    // set new third biggest
    mov w4, w7
    mov w5, w8

biggest_cont:
    cmp x7, 1023 // this is the limit of numbers I have hardcoded it
    beq mul_biggests

    // go to next iter
    add x7, x7, #1
    b biggest_next




mul_biggests:
    mul x0, x0, x2
    mul x21, x0, x4 // x21 holds the answer

    // put the answer into the computer memory for later
    adrp x0, p1_answer@PAGE
    add x0, x0, p1_answer@PAGEOFF
    str x21, [x0]

    // go to part 2
    b find_smallests

// find the smallest three numbers
find_smallests:
    mov w0, #0 // first max number
    mov w1, #1024 // first max count
    mov w2, #0 // second max number
    mov w3, #1024 // second max count
    mov w4, #0 // second max count
    mov w5, #1024 // third max count

    // x6 = addr of counts
    adrp x6, counts@PAGE
    add x6, x6, counts@PAGEOFF

    mov x7, #0 // index into array of counts


smallest_next:
    // load the next count
    add x8, x6, x7
    ldrb w8, [x8]

    // we don't count numbers that appeared zero times as the ones which
    // appeared least often
    cmp x8, #0
    beq smallest_cont

    cmp w8, w1
    b.gt smallest_second
    // this count is smallest
    // shift 1st->2nd, 2nd->3rd
    mov w4, w2
    mov w5, w3
    mov w2, w0
    mov w3, w1
    // set new biggest
    mov w0, w7
    mov w1, w8

    b smallest_cont 

smallest_second:
    cmp w8, w3
    b.gt smallest_third
    // this is the second smallest count
    // shift 2nd -> 3rd
    mov w4, w2
    mov w5, w3

    // set new second biggest
    mov w2, w7
    mov w3, w8
    b smallest_cont


smallest_third:
    cmp w8, w5
    b.gt smallest_cont
    // this count is the third biggest
    // set new third biggest
    mov w4, w7
    mov w5, w8

smallest_cont:
    cmp x7, 1023 // the max number of counts I have decreed
    beq mul_smallests

    // go to next iter
    add x7, x7, #1
    b smallest_next

mul_smallests:
    mul x0, x0, x2
    mul x21, x0, x4

    // put the answer into memory
    adrp x0, p2_answer@PAGE
    add x0, x0, p2_answer@PAGEOFF
    str x21, [x0]

    mov x24, #0 // x24 has what part we're gonna output
    b output_answers

output_answers:
   // set the output part to part 2 for the next time we in here
   cmp x24, #1
   b.gt done
   
   mov x0, #8
   mul x0, x0, x24 // addr offset to answer part
   add x24, x24, 1

   adrp x1, p1_answer@PAGE
   add x1, x1, p1_answer@PAGEOFF
   add x1, x1, x0 // add offset to answer for part

   ldr x21, [x1]

// This will try to print the sum of all the bigest numbers found in part 1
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
    // why I hear you asking -- i don't know it just seems to work if we do this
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

    coucou:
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
// why isn't the last digit printed in the loop above?
// I don't know, it didn't work so we print it here!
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

