# TMInt - Swift Interface to LibTomMath

This is a Swift Interface to [LibTomMath](http://www.libtom.net/LibTomMath/), a free open source portable number theoretic multiple-precision integer (MPI) library written entirely in C. It greatly simplifies using the LibTomMath library so, instead of this:
```c
/* a: 0->5 */
mp_set(&a, 5u);
/* a: 5-> b: -5 */
DO(mp_neg(&a, &b));
EXPECT(mp_cmp(&a, &b) == MP_GT);
EXPECT(mp_cmp(&b, &a) == MP_LT);
EXPECT(mp_isneg(&b));
```
you can write Swift code (from the included *TMIntTests*):
```swift
/* a: 0->5 */
var a = TMInt(5)
		
/* a: 5-> b: -5 */
var b = -a
#expect(a > b)
#expect(b < a)
#expect(b.isNeg)
```

## Using in Swift
As an example, the following Swift code calculates an arbitrary-precision factorial and then writes out the result with `print()`. Note that *TMInt* numbers support interpolation and *String* conversions to/from any radix.
```swift
import TMInt

// calculate a factorial
let n: TMInt = 100
let r = (1...n).reduce(1, *)
print("\(n)! = \(r)")
```

with the following output:
```
100! = 93326215443944152681699238856266700490715968264381621468592963895217599993229915608941463976156518286253697920827223758251185210916864000000000000000000000000
```

## Protocol Support
The *TMInt* package implements full *SignedInteger* protocol compliance for *LibTomMath* so that *TMInt* numbers can be treated just like a standard Swift integer (e.g., Int, Int64, etc.).

*SignedInteger* compliance includes support for the following:

1. Full mathmematical operations like multiplication, addition, subtraction, division, negation, magnitude, and modulus.
2. Comparison operators like `<`, `>`, `==`, `<=`, and `>=` which work across integer types.
3. Logical operations like *and* (`&`), *or* (`|`), *xor* (`^`), *complement* (`~`), and *shifts* (`<<`, `>>`).
4. Integer/real conversions.
5. Arbitrary-precision random number generation with support for user-defined random generators. For example:
```swift
struct GenOnes : RandomNumberGenerator {
    func next() -> UInt64 { UInt64.max }
}
		
var genOnes = GenOnes()
for n in 1..<1024 {
    var a = TMInt.rand(digits: n, using: &genOnes)
    a += 1
    let b = a >> (n * TMInt.bitsPerDigit)
    #expect(b == 1)
}
```

## Added Support
*TMInt* provides the following extra functions:

1. Prime number generation and detection.
2. Mathematical operations with modulus and optimizations for large integers.
3. Integer logarithms, roots, and powers.
4. Optimized number squaring and single-digit math operations.
5. Bit picking to get, set, or toggle the *n*th bit of a number. For example:
```swift
let a: TMInt = 0b0110_0100 // = 100
#expect(a.get(bit: 0) == false)
#expect(a.get(bit: 2) == true)
#expect(a.get(bit: 4) == false)
#expect(a.get(bit: 6) == true)
		
// maximum possible bit
let maxBits = TMInt.bitsPerDigit * a.digits - 1
#expect(a.isValid(bit: maxBits) == true)
a.set(bit: maxBits)
#expect(a.get(bit: maxBits) == true)
		
// check toggle function
a.toggle(bit: maxBits)
#expect(a == 100)
		
// outside valid range
#expect(a.get(bit: -2) == false)
#expect(a.isValid(bit: maxBits+1) == false)
```

## Testing
Tests are located in `TMIntTests.swift`. By default tests are performed using parallel tasks. Settings can be changed by editing the test scheme.

Timing tests are located in `TimingTests.swift`. These are not currently performed and have not been implemented.

## Documentation
*TMInt* documentation is included in the *TMInt.docarchive*, which is readable by *XCode*, *DocC Viewer*, and *Dash*.
Documentation is online at [TMInt] (https://mgriebling.github.io/TMInt/documentation/tmint).

## Building and Installing
Just include the following package in your Swift project `https://github.com/mgriebling/TMInt.git`. The *LibTomMath* library is automatically pulled in from the most recent *development* branch.
