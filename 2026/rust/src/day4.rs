use std::fs::File;
use std::io::Read;

pub fn doit() {
    let mut input_file = File::open("../inputs/day4.txt").unwrap();
    let mut part1_input = String::new();
    input_file.read_to_string(&mut part1_input).unwrap();

    let mut seq = Sequence::new();
    let mut total = 0;
    for line in part1_input.lines() {
        seq.reset();
        while !seq.check(line) {
            seq.next()
        }
        total += seq.cur.len();
    }

    println!("p1 total = {}", total);

    // part 2
    let part2_input = part1_input.replace('\n', "");
    seq.reset();
    while !seq.check_and_update(&part2_input) {}
    println!("p2 total = {}", seq.cur.len());
}

struct Sequence {
    cur: Vec<char>,
    ftc: Vec<Option<usize>>,
}

impl Sequence {
    fn new() -> Self {
        Self {
            cur: vec!['r'],
            ftc: vec![None],
        }
    }

    fn reset(&mut self) {
        self.cur.truncate(1);
        self.cur[0] = 'r';
        self.ftc.truncate(1);
        self.ftc[0] = None;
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

    /// TODO: blah blah blah comment on the algorithm
    fn check_and_update(&mut self, line: &str) -> bool {
        for (i, c) in line.chars().enumerate() {
            if c == '?' {
                continue;
            }

            let seq_idx = i % self.cur.len();
            let cur_char = self.cur[seq_idx];
            if cur_char != c {
                let next_char = next_char(cur_char).unwrap_or('r');

                match self.ftc[seq_idx] {
                    Some(cur_idx) if cur_idx != i => {
                        self.reset_up_to_pos(self.cur.len());
                        self.cur.push('r');
                        self.ftc.fill(None);
                        self.ftc.push(None);
                    }
                    Some(_) => {
                        self.cur[seq_idx] = next_char;
                    }
                    None => {
                        self.cur[seq_idx] = next_char;
                        self.ftc[seq_idx] = Some(i);
                    }
                }

                return false;
            }
        }

        true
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
