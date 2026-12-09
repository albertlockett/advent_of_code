const input = "[0->4] [/2] [oct] [8] [*7] [1->9] [*6] [bksp] [9]";
//const input = "[9] [*9] [/2] [1->9] [oct] [bksp]";
const buttonsRaw = input.split(" ")
const buttons = buttonsRaw.map(button => {
  if (button.includes("->")) {
    return { 
      type: "replace",
      from: Number(button.charAt(1)),
      to: Number(button.charAt(4)),
    }
  }
  if (button.includes("/")) {
    return {
      type: "div",
      by: Number(button.charAt(2))
    }
  }
  if (button.includes("*")) {
    return {
      type: "mul",
      by: Number(button.charAt(2))
    }
  }
  if (button.includes("o")) {
    return {
      type: "oct"
    }
  }
  if (button.includes("b")) {
    return {
      type: "bksp"
    }
  }
  return {
    type: "append",
    val: Number(button.charAt(1))
  }
})

let vals = {}

for (let i = -1; i < buttons.length; i++) {
  for (let j = -1; j < buttons.length; j++) {
    for (let k = -1; k < buttons.length; k++) {
      const combosRaw = [];
      const combo = [];
      if (i >= 0) {
        combo.push(buttons[i])
        combosRaw.push(buttonsRaw[i])
      }
      if (j >= 0) {
        combo.push(buttons[j])
        combosRaw.push(buttonsRaw[j])
      }
      if (k >= 0) {
        combo.push(buttons[k])
        combosRaw.push(buttonsRaw[k])
      }

      const val = computeVal(combo)
      console.log(val, combo, combosRaw)
      if (vals[val] === undefined) {
        vals[val] = combosRaw.join("")
      }
    }
  }
}

let sum = 0;
for (val of Object.keys(vals)) {
  const combo = vals[val]
  console.log(`${val} ${combo}`)
  sum += Number(val)
}
console.log("total = ", sum)

function computeVal(combo) {
  let val = 0;
  for (button of combo) {
    switch (button.type) {
      case "append":
        const digs = toDigits(val);
        digs.push(button.val);
        val = fromDigits(digs)
        break
      case "div":
        val = Math.floor(val / button.by);
        break
      case "mul":
        val = Math.floor(val * button.by);
        break
      case "replace":
        val = fromDigits(toDigits(val).map((dig) => {
          return dig === button.from ? button.to : dig
        }))
        break
      case "oct":
        val = Number(val.toString(8))
        break
      case "bksp": {
        const digs = toDigits(val);
        digs.pop();
        val = fromDigits(digs);
        break
      }
    }
  }

  return val
}

function toDigits(val) {
  return `${val}`.split("").map(Number)
}

function fromDigits(digits) {
  return digits.reduce((acc, cum) => {
    return acc * 10 + cum
  }, 0)
}


