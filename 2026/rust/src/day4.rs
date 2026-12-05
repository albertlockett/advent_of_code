use std::fs::File;
use std::io::Read;

pub fn doit() {
    let mut input_file = File::open("../inputs/day4.txt").unwrap();
    let mut part1_input = String::new();
    input_file.read_to_string(&mut part1_input).unwrap();
    let part2_input = part1_input.replace('\n', "");

    for input in [part1_input, part2_input] {
        let mut seq = Sequence::new();
        let mut total = 0;
        for line in input.lines() {
            let mut i = 0;
            seq.reset();
            while !seq.check(line) {
                seq.next();
                i +=1;
                if i % 1_000_000_000 == 0 {
                    println!("tried {}M combinations. curr len = {}", i / 1_000_000_000, seq.cur.len());
                }
            }
            total += seq.cur.len();
        }

        println!("total = {}", total);
    }

    // part 2
}

struct Sequence {
    cur: Vec<char>,
}

impl Sequence {
    fn new() -> Self {
        Self { cur: vec!['r'] }
    }

    fn reset(&mut self) {
        self.cur.truncate(1);
        self.cur[0] = 'r';
    }

    fn check(&self, line: &str) -> bool {
        for (i, c) in line.chars().enumerate() {
            if c == '?' {
                continue;
            }
            if self.cur[i % self.cur.len()] != c {
                return false;
            }
        }

        true
    }

    fn next(&mut self) {
        for i in 0..self.cur.len() {
            if let Some(next_char) = next_char(self.cur[i]) {
                self.cur[i] = next_char;
                self.reset_up_to_pos(i);
                return;
            }
        }

        // add new char
        self.reset_up_to_pos(self.cur.len());
        self.cur.push('r');
    }

    fn reset_up_to_pos(&mut self, i: usize) {
        for i in 0..i {
            self.cur[i] = 'r';
        }
    }
}

fn next_char(curr_char: char) -> Option<char> {
    match curr_char {
        'r' => Some('o'),
        'o' => Some('y'),
        'y' => Some('g'),
        'g' => Some('b'),
        'b' => Some('v'),
        _ => None,
    }
}

#[cfg(test)]
mod test {
    use super::*;

    #[test]
    fn test_print_sequences() {
        let mut seq = Sequence::new();
        let mut i = 0;
        loop {
            i += 1;
            let s: String = seq.cur.iter().collect();
            println!("{}, {}", i, s);
            seq.next();
            if seq.cur.len() > 5 {
                break;
            }
        }
    }

    #[test]
    fn test_matches_stuff() {
        let seq = Sequence {
            cur: vec!['r', 'g', 'b'],
        };
        assert!(seq.check("rgbrgbrgbr"));

        let seq = Sequence {
            cur: vec!['v', 'r'],
        };
        assert!(seq.check("?rv"));

        let seq = Sequence {
            cur: vec!['o', 'v', 'y', 'v', 'o'],
        };
        assert!(!seq.check("b??v???y"));

        let seq = Sequence {
            cur: vec!['o', 'v', 'y', 'v', 'o'],
        };
        assert!(seq.check("o??v???y"));
    }
}
