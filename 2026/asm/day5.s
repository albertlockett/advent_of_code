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

// hold all the numbers we found
numbers_found: .space 8092 * 8

p1_answer: .dword 0
p2_answer: .dword 0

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
    // TODO: check we actually found the input file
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

    // number (e.g between ascii 0->9 inclusive)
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
    add x5, x5, #2
    b read_char

read_replace_inst:
    add x5, x5, #3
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
    // x8 =  address of buttons
    adrp x8, buttons@PAGE
    add x8, x8, buttons@PAGEOFF

    lsr x7, x7, #2 // number of buttons
    mov x6, #0 // curr button combo

    adrp x12, numbers_found@PAGE
    add x12, x12, numbers_found@PAGEOFF

    mov x13, #0 // the offset into our numbers_found

calc_combo_val:
    mov x5, #0 // the current value (digit in each byte)
    mov x4, #0 // button combo offset

do_button_press:
    // get offset within button list from combo
    mov x0, x6
    lsr x0, x0, x4 // shift combo
    and x0, x0, 0xFF // mask

    // when x0 points beyond the number of buttons
    // (e.g. indexes beyond the end), it means no button
    // is pressed in this button press combo
    cmp x0, x7
    beq do_button_press_cont

    // button number to offset
    lsl x0, x0, 2

    // now x0 holds the encoded instruction
    ldr w0, [x8, x0]

    // move the op code into x1
    mov x1, x0
    and x1, x1, 0xFF

button_press_append:
    // continue if not this op code
    cmp x1, #0
    bne button_press_replace

    // move the digit to append into x1
    mov x1, x0
    lsr x1, x1, #8

    // append the digit
    lsl x5, x5, #8
    add x5, x5, x1

    b do_button_press_cont


button_press_replace:
    // continue if not this this op code
    cmp x1, #3
    bne button_press_bksp

    lsr x1, x0, #8 // target
    and x1, x1, 0xFF

    lsr x0, x0, #16 // replacement
    and x0, x0, 0xFF

    mov x9, #0 // offset of digit replace

button_press_replace_digit:
    // digit to replace in x2
    lsr x2, x5, x9
    and x2, x2, 0xFF

    cmp x2, x1
    bne button_press_replace_cont

    // mask
    mov x2, 0xFF
    lsl x2, x2, x9
    mvn x2, x2

    // zero out replacement digit
    and x5, x5, x2

    // shift the replacement digit
    mov x2, x0
    lsl x2, x2, x9

    // replace digit
    orr x5, x5, x2

button_press_replace_cont:
    add x9, x9, #8

    // check to ensure we're not going to be zerong
    // any more leading zeros
    lsr x2, x5, x9
    cmp x2, #0
    beq do_button_press_cont

    // break if we've shifted all the digs
    cmp x9, #64
    bne button_press_replace_digit

    b do_button_press_cont


button_press_bksp:
    // continue if not this op code
    cmp x1, #5
    bne button_press_convert_digs_to_value

    lsr x5, x5, #8

    b do_button_press_cont

// the three instructions below require the value to be the
// actual value, not just digits
button_press_convert_digs_to_value:
    mov x2, x5
    mov x5, #0  // tmp value
    mov x3, #10 // constant 10
    mov x9, #64 // how far to shift value

button_press_convert_dig_to_val_next:
    // shift by 10
    mul x5, x5, x3

    // get next most sig digit
    sub x9, x9, #8
    lsr x10, x2, x9
    and x10, x10, 0xFF

    // add next most sig dig
    add x5, x5, x10

    cmp x9, #0
    bne button_press_convert_dig_to_val_next

button_press_mul:
    // continue if not this this op code
    cmp x1, #1
    bne button_press_div

    // mov the digit to multiply by into x1
    mov x1, x0
    lsr x1, x1, #8

    // do multiplication
    mul x5, x5, x1

    // go convert back to digits
    b button_press_convert_decimal

button_press_div:
    // continue if not this this op code
    cmp x1, #2
    bne button_press_oct

    // mov the digit to divide by into x1
    mov x1, x0
    lsr x1, x1, #8

    // do the division
    udiv x5, x5, x1

    // go convert back to digits
    b button_press_convert_decimal


button_press_oct:
    // continue if not this this op code
    cmp x1, #4
    bne do_button_press_cont

    mov x0, x5 // tmp value for value
    mov x3, #8 // constant of 8
    mov x9, #0 // offset of next digit location
    mov x5, #0 // reset the value

button_press_oct_convert_digit:
    udiv x1, x0, x3 // x1 = x0 / 8
    mul x2, x1, x3  // x2 = x1 * 8
    sub x2, x0, x2 // x2 is the remainder
    mov x0, x1 // x0 (for next loop) is result of division

    // set the digit
    lsl x2, x2, x9
    add x5, x5, x2

    // incr offset
    add x9, x9, #8

    cmp x1, #0
    bne button_press_oct_convert_digit

    // press the next button
    b do_button_press_cont


// convert the "value" in x5 to its digits
//
// should jump here after div/mul which leave x5 (value reg)
// in this state.
//
// jumps to d_button_press_cont after
button_press_convert_decimal:
    mov x0, x5 // tmp value for value
    mov x3, #10 // constant of 10
    mov x9, #0 // offset of next digit location
    mov x5, #0
button_press_convert_decimal_digit:
    udiv x1, x0, x3 // x1 = x0 / 10
    mul x2, x1, x3  // x2 = x1 * 10
    sub x2, x0, x2  // x2 = remainder
    mov x0, x1 // x0 (for next loop) is result of division

    // shift and set digit
    lsl x2, x2, x9
    add x5, x5, x2

    // incr offset
    add x9, x9, #8
    cmp x1, #0
    bne button_press_convert_decimal_digit

    // fall through to button_press_cont

do_button_press_cont:
    // check effectively if we already did the 3 button combo
    cmp x4, #16
    beq do_button_press_fin

    // continue with current combo
    add x4, x4, #8
    b do_button_press


do_button_press_fin:
    mov x0, #0

do_button_press_fin_next:
    // if we've reached the end of found nums, continue
    cmp x0, x13
    beq do_button_press_fin_append_num
    ldr x1, [x12, x0]
    add x0, x0, #8

    // if it's an already found number, go to next combo
    cmp x1, x5
    beq next_combo

    b do_button_press_fin_next

// convert to declimal then append!
do_button_press_fin_append_num:
    // store the found number
    str x5, [x12, x13]

    // increment offset into our number storage
    add x13, x13, #8

    b next_combo


next_combo:
    add x6, x6, #1
    // mask to zeroth digit
    mov x0, x6
    // check if zeroth digit points beyond butons
    and x0, x0, 0xFF
    cmp x0, x7
    bgt next_combo_incr_first_pos
    b calc_combo_val

next_combo_incr_first_pos:
    // clear zeroth digit and add 1 to first digit
    and x6, x6, 0xFFFF00
    add x6, x6, 0x100

    // check if first digit points beyond buttons
    mov x0, x6
    lsr x0, x0, #8
    and x0, x0, 0xFF
    cmp x0, x7
    bgt next_combo_incr_second_pos
    b calc_combo_val

next_combo_incr_second_pos:
    // clear zero & first digits, increment second
    and x6, x6, 0xFF0000
    add x6, x6, 0x10000

    // check if second digit beyond buttons
    mov x0, x6
    lsr x0, x0, #16
    and x0, x0, 0xFF
    cmp x0, x7
    bgt sum_found_numbers
    b calc_combo_val

sum_found_numbers:
    // convert all the numbers to decimal
    mov x0, #0

sum_found_convert_next_num:
    ldr x2, [x12, x0]
    mov x5, #0  // tmp value
    mov x3, #10 // constant 10
    mov x9, #64 // how far to shift value
sum_found_convert_next_dig:
    // shift by 10
    mul x5, x5, x3

    // get next most sig digit
    sub x9, x9, #8
    lsr x10, x2, x9
    and x10, x10, 0xFF

    // add next most sig dig
    add x5, x5, x10

    cmp x9, #0
    bne sum_found_convert_next_dig

    // put it back in memory
    str x5, [x12, x0]

    add x0, x0, #8
    cmp x0, x13
    beq all_numbers_converted

    b sum_found_convert_next_num

all_numbers_converted:
    mov x0, #0 // sum
    mov x9, #0 // offset
add_next_found_num:
    ldr x1, [x12, x9]
    add x0, x0, x1
    add x9, x9, #8
    cmp x9, x13
    beq add_numbers_done 
    b add_next_found_num
add_numbers_done:
   adrp x1, p1_answer@PAGE
   add x1, x1, p1_answer@PAGEOFF
   str x0, [x1]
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
