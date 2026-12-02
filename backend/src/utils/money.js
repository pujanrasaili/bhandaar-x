// Money is calculated in whole paisa (integers) to avoid floating-point errors.
const toPaisa = (value) => Math.round(Number(value ?? 0) * 100);

module.exports = { toPaisa };
