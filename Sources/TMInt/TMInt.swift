//
//  TMInt.swift
//  TestLibTomMath
//
//  Created by Michael Griebling on 08.12.2026.
//

import Foundation
import libtommath

/// Extended the base *mp_int* to have *Codable* protocol compliant.  This automatically
/// makes *TIMInt* compliant.
extension mp_int: @retroactive Codable {
	
	public func encode(to encoder: any Encoder) throws {
		var container = encoder.container(keyedBy: CodingKeys.self)
		try container.encode(self.sign.rawValue, forKey: .sign)
		try container.encode(self.used, forKey: .used)
		try container.encode(self.alloc, forKey: .alloc)
		
		// extract the number
		var data = [mp_digit]()
		for i in 0..<Int(used) {
			data.append(self.dp[i])
		}
		try container.encode(data, forKey: .dp)
	}
	
	public init(from decoder: any Decoder) throws {
		let values = try decoder.container(keyedBy: CodingKeys.self)
		let signValue = try values.decode(UInt32.self, forKey: .sign)
		let sign = mp_sign(signValue)
		let used = try values.decode(Int32.self, forKey: .used)
		let alloc = try values.decode(Int32.self, forKey: .alloc)
		let data = try values.decode([mp_digit].self, forKey: .dp)
		var x = mp_int()
		let _ = mp_init(&x)   // allocate space for the new number
		x.used = used
		x.sign = sign
		x.alloc = alloc
		
		// copy over the data
		for i in 0..<Int(used) {
			x.dp[i] = data[i]
		}
		self = x
	}
	
	enum CodingKeys: String, CodingKey {
		case sign, used, alloc, dp
	}
	
	/// Basic initialization and C-based memory allocation.
	init(int: Int) {
		self = mp_int()
		let _ = mp_init(&self) // allocate memory for extended integer digits
	}
}

/// A Swift interface to the *LibTomMath* C-based library.  *TMInt* is compliant to the
/// *SignedInteger* protocol so that it can be used anywhere the standard Swift integer
/// types are used. Special extensions include prime number algorithms, optimized math
/// functions, and integer power, log, and root routines.
final public class TMInt: SignedInteger, Codable { // Sendable TBD
	/// Extended integer storage for the *mp_int* type that includes a heap-allocated
	/// extension. By encapsulating this type in a Swift class, memory management is
	/// taken care of automatically. See _deinit()_.
	var x = mp_int(int: 0)

	/// Returns *true* iff *self* is equal to 0.
	public var isZero: Bool   { x.used == 0 }
	
	/// Returns *true* iff *self* < 0.
	public var isNeg: Bool    { x.sign == MP_NEG }
	
	/// Returns *true* iff *self* modulo 2 is equal to 0.
	public var isEven: Bool   { x.used == 0 || (x.dp[0] & 1) == 0 }
	
	/// Returns *true* iff *self* modulo 2 is equal to 1.
	public var isOdd: Bool    { !isEven }
	
	/// Returns the number of allocated *digits* in self. Note: not all digits may be used.
	public var digits: Int    { Int(x.alloc) }
	
	/// Returns an *Int* representation of *self*.  If *self* is too large for an *Int*, the
	/// least significant bits are returned.
	public var int: Int       { Int(mp_get_i64(&x)) }
	
	/// Returns a *UInt* representation of *self*.  If *self* is too large ,the least significant
	/// bits are returned. Negative numbers are returned in two's complement format.
	public var uint: UInt	   { UInt(mp_get_mag_ul(&x)) }
	
	/// Returns a *Double* representation of *self*. If *self* has too many bits to be
	/// represented by a *Double*, the most significant bits are returned.
	public var double: Double { mp_get_double(&x) }
	
	/// Returns *true* iff *self* is a perfect square.
	public var isSquare: Bool {
		var isSquare: Bool = false
		let _ = mp_is_square(&x, &isSquare)
		return isSquare
	}
	
	/// Returns the number of bits contained in a *Digit* of a *TMInt* number.
	static public var bitsPerDigit: Int { Int(MP_DIGIT_BIT) }
	
	/// Return a *Digit* mask encompassing all valid bits within a *Digit*.
	static public var digitMask: UInt   { (1<<TMInt.bitsPerDigit) - 1 }
	
	/// Initializes a *TMInt* with an *Int*. On all Apple platforms this will be an *Int64*.
	public init(_ int: Int = 0) { mp_set_i64(&x, Int64(int)) }
	
	/// Initializes a *TMInt* with a *UInt*.  On all Apple platforms this will be an *UInt64*.
	public init(_ uint: UInt)   { mp_set_u64(&x, UInt64(uint)) }
	
	/// Automatically deallocates internal storage for *mp_int* heap memory.
	deinit { mp_clear(&x) }  // clear allocated memory
	
	// MARK: - Hashable compliance
	/// Hash function for the *TMInt* value.
	public func hash(into hasher: inout Hasher) {
		var hvalue: mp_hval = 0
		let _ = mp_hash(&x, &hvalue)
		hasher.combine(hvalue)
	}
	
	// MARK: - mp_int init
	/// Initialization of *TMInt* from an *mp_int* value.
	init(_ s: mp_int) { self.x = s }
	
	// MARK: - Numeric & SignedNumeric
	/// Magnitude of *self*.
	public var magnitude: TMInt {
		let b: TMInt = 0
		let _ = mp_abs(&x, &b.x)
		return b
	}
	
	/// Initializes the *TMInt* with an integer value which is exactly representable. Returns *nil*
	/// otherwise.
	public convenience init?<T: BinaryInteger>(exactly source: T) {
		guard let exact = Int(exactly: source) else { return nil }
		self.init(exact)
	}
	
	static public func + <T: BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let c: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			let _ = mp_add_d(&lhs.x, mp_digit(rhs), &c.x)
		} else {
			if let rhs = rhs as? TMInt {
				let _ = mp_add(&lhs.x, &rhs.x, &c.x)
			} else {
				return lhs + rhs
			}
		}
		return c
	}
	
	static public func - <T: BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let c: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			let _ = mp_sub_d(&lhs.x, mp_digit(rhs), &c.x)
		} else {
			if let rhs = rhs as? TMInt {
				let _ = mp_sub(&lhs.x, &rhs.x, &c.x)
			} else {
				return lhs - rhs
			}
		}
		return c
	}
	
	static public func * <T: BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let c: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			if rhs == 2 {
				// special case optimization
				let _ = mp_mul_2(&lhs.x, &c.x)
			} else {
				let _ = mp_mul_d(&lhs.x, mp_digit(rhs), &c.x)
			}
		} else {
			let rhs = rhs as! TMInt
			let _ = mp_mul(&lhs.x, &rhs.x, &c.x)
		}
		return c
	}
	
	static public func *= <T: BinaryInteger> (lhs: inout TMInt, rhs: T) {
		lhs = lhs * rhs
	}
	
	// MARK: - BinaryInteger
	static public var isSigned: Bool { true }
	
	public var words: [UInt] {
		let numBytes = mp_sbin_size(&x)
		var bytes = [UInt8](repeating: 0, count: numBytes)
		var written: Int = 0
		
		// get bytes in self
		let result = mp_to_sbin(&x, &bytes, numBytes, &written)
		
		// convert bytes to words
		if result == MP_OKAY, written == numBytes {
			var words = [UInt]()
			let bytesPerWord = UInt.bitWidth / UInt8.bitWidth
			words.reserveCapacity(numBytes / bytesPerWord + 1)
			for byteIndex in stride(from: 0, to: numBytes, by: bytesPerWord) {
				var word = UInt(0)
				for i in 0..<bytesPerWord {
					if byteIndex+i < numBytes {
						word <<= UInt8.bitWidth; word |= UInt(bytes[byteIndex+i])
					}
				}
				words.append(word)
			}
			return words
		}
		return []
	}
	
	public var bitWidth: Int { Int(mp_count_bits(&x)) }
	
	public var trailingZeroBitCount: Int { Int(mp_cnt_lsb(&x)) }
	
	public convenience init?<T: BinaryFloatingPoint>(exactly source: T) {
		guard let exact = Int(exactly: source) else { return nil }
		self.init(exact)
	}
	
	public convenience init<T: BinaryFloatingPoint>(_ source: T) {
		self.init()
		let _ = mp_set_double(&x, Double(source))
	}
	
	public convenience init<T: BinaryInteger>(_ source: T) {
		self.init(Int(source))
	}
	
	public convenience init<T: BinaryInteger>(truncatingIfNeeded source: T) {
		self.init(Int(truncatingIfNeeded: source))
	}
	
	public convenience init<T: BinaryInteger>(clamping source: T) {
		self.init(Int(clamping: source))
	}
	
	/// Returns the result from *lhs* / *rhs*.  Any remainder is discarded.
	static public func / <T:BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let (d, _) = lhs / rhs
		return d
	}
	
	/// Returns the result and remainder from *lhs* / *rhs*.
	static public func / <T:BinaryInteger> (lhs: TMInt, rhs: T) -> (d: TMInt, r: TMInt) {
		let d: TMInt = 0
		var r: mp_digit = 0
		let s: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			if rhs == 2 {
				// special case
				let _ = mp_div_2(&lhs.x, &d.x)
			} else {
				let _ = mp_div_d(&lhs.x, mp_digit(rhs), &d.x, &r)
			}
			return (d, TMInt(r))
		} else {
			let rhs = rhs as! TMInt
			let _ = mp_div(&lhs.x, &rhs.x, &d.x, &s.x)
			return (d, s)
		}
	}
	
	/// Returns  the result from *lhs* /= *rhs*.  Any remainder is discarded.
	static public func /= <T:BinaryInteger> (lhs: inout TMInt, rhs: T) {
		lhs = lhs / rhs
	}
	
	/// Returns  the remainder from *lhs* / *rhs*.
	static public func % <T:BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let (_, r) = lhs / rhs
		return r
	}
	
	/// Returns  the remainder from *lhs* /= *rhs*. 
	static public func %= <T:BinaryInteger> (lhs: inout TMInt, rhs: T) {
		lhs = lhs % rhs
	}
	
	/// Performs an in-place bitwise *and* of *lhs* by *rhs*.  Inputs are treated as 2's
	/// complement numbers.
	static public func &= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_and(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	
	/// Performs an in-place bitwise *or* of *lhs* by *rhs*.  Inputs are treated as 2's
	/// complement numbers.
	static public func |= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_or(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	
	/// Performs an in-place bitwise *exclusive or* of *lhs* by *rhs*.  Inputs are treated as 2's
	/// complement numbers.
	static public func ^= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_xor(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	
	/// Shifts *lhs* right in-place by *rhs* bits.  Sign extension is employed.
	static public func >>= <T: BinaryInteger> (lhs: inout TMInt, rhs: T) {
		var c = mp_int(int: 0)
		let _ = mp_signed_rsh(&lhs.x, Int32(rhs), &c)
		lhs.x = c
	}
	
	/// Shifts *lhs* left in place by *rhs* bits.  Sign extension is employed.
	static public func <<= <T: BinaryInteger> (lhs: inout TMInt, rhs: T) {
		var c = mp_int(int: 0)
		let _ = mp_mul_2d(&lhs.x, Int32(rhs), &c)
		lhs.x = c
	}
	
	/// Returns a 1's complement of *x* where *x* is treated as a 2's complement number.
	static public prefix func ~ (x: TMInt) -> TMInt {
		let b: TMInt = 0
		let _ = mp_complement(&x.x, &b.x)
		return b
	}
	
	static public func == <T: BinaryInteger> (lhs: TMInt, rhs: T) -> Bool {
		let rhs = rhs is Int ? TMInt(rhs) : rhs as! TMInt
		return mp_cmp(&lhs.x, &rhs.x) == MP_EQ
	}
	static public func < (lhs: TMInt, rhs: TMInt) -> Bool {
		mp_cmp(&lhs.x, &rhs.x) == MP_LT
	}
}

// MARK: - Bit Manipulation Function
extension TMInt {
	
	private func getBitLimb(_ b: Int) -> (bit: mp_digit, limb: Int) {
		let limb = b / Int(MP_DIGIT_BIT)
		let bit = mp_digit(1) << (b % Int(MP_DIGIT_BIT))
		return (bit, limb)
	}
	
	/// Returns *true* iff *b* represents a valid bit in *self*.
	public func isValid(bit b: Int) -> Bool {
		let limb = b / Int(MP_DIGIT_BIT)
		guard b >= 0, limb >= 0, limb < x.alloc else { return false }
		return true
	}
	
	/// Returns the *b*th bit of *self* where *true* represents a set bit and *false* represents
	/// a cleared bit.
	public func get(bit b: Int) -> Bool {
		guard isValid(bit: b) else { return false }
		let (bit, limb) = getBitLimb(b)
		return x.dp[limb] & bit != 0
	}
	
	/// Sets the *b*th bit of *self*.
	public func set(bit b: Int) {
		guard isValid(bit: b) else { return }
		let (bit, limb) = getBitLimb(b)
		x.dp[limb] |= bit
	}
	
	/// Toggles the *b*th bit of *self*.
	public func toggle(bit b: Int) {
		guard isValid(bit: b) else { return }
		let (bit, limb) = getBitLimb(b)
		x.dp[limb] ^= bit
	}
}

// MARK: - Operations on this TMInt instance
extension TMInt {
	
	/// Returns *self* + *b*
	public func add<T: SignedInteger>(b: T) -> TMInt { self + b }
	
	/// Returns (*self* + *b*) mod  *c*
	public func add(b: TMInt, c: TMInt) -> TMInt {
		let d = TMInt(0)
		let _ = mp_addmod(&x, &b.x, &c.x, &d.x)
		return d
	}
	
	/// Returns *self* − *b*
	public func sub<T: SignedInteger>(b: T) -> TMInt { self - b }
	
	/// Returns (*self* - *b*) mod  *c*
	public func sub(b: TMInt, c: TMInt) -> TMInt {
		let d = TMInt(0)
		let _ = mp_submod(&x, &b.x, &c.x, &d.x)
		return d
	}
	
	/// Returns *self* × *b*
	public func mul<T: SignedInteger>(b: T) -> TMInt { self * b }
	
	/// Returns (*self* - *b*) mod  *c*
	public func mul(b: TMInt, c: TMInt) -> TMInt {
		let d = TMInt(0)
		let _ = mp_mulmod(&x, &b.x, &c.x, &d.x)
		return d
	}
	
	/// Returns integer result of *self* / *b*, ignoring the remainder.
	public func div<T: SignedInteger>(b: T) -> TMInt { self / b }
	
	/// Returns the remainder of *self* / *b*.
	public func mod<T: SignedInteger>(b: T) -> TMInt { self % b }
	
	/// Returns *self* and *b*
	public func and(b: TMInt) -> TMInt { self & b }
	
	/// Returns *self* or *b*
	public func or(b: TMInt) -> TMInt { self | b }
	
	/// Returns *self* xor *b*
	public func xor(b: TMInt) -> TMInt { self ^ b }
	
	/// Returns a 1's complement of *self* where *self* is treated as a 2's complement number.
	public func complement() -> TMInt { ~self }
	
	/// Extends *self* to *size* Digits.
	public func grow(to size: Int) {
		let _ = mp_grow(&x, Int32(size))
	}
	
	/// This function will set *self* to zeros without changing the amount of 	allocated memory.
	public func zero() { mp_zero(&x) }
	
	/// Similar to C's posfix operator *++* or Swift's *+=* operator. *self* is modified.
	/// - Parameters:
	/// - Parameter a: Optional increment amount. Defaults to 1.
	public func inc <T:SignedInteger> (by a: T = Int(1)) {
		var r = mp_int(int: 0)
		let _ = mp_add_d(&x, mp_digit(a), &r)
		x = r
	}
	
	/// Similar to C's posfix operator *--* or Swift's *-=* operator. *self* is modified.
	/// - Parameters:
	/// - Parameter a: Optional decrement amount. Defaults to 1.
	public func dec <T:SignedInteger> (by a: T = Int(1)) {
		var r = mp_int(int: 0)
		let _ = mp_sub_d(&x, mp_digit(a), &r)
		x = r
	}
}

// MARK: - Utility Functions
extension TMInt {
	
	/// Returns *lhs* divided by *digit*, ignoring any remainder.
	static func divDigit (lhs: inout TMInt, digit: Int) {
		var r = mp_int(int: 0)
		var d = mp_digit(0)
		let _ = mp_div_d(&lhs.x, mp_digit(digit), &r, &d)
		lhs.x = r
	}
	
	/// This will multiply *a* by *2ᵇ* and return the result. If the value of *b* is less than or equal
	/// to zero the function will return *a* without performing any further actions. The multiplication
	/// itself is implemented as a right-shift operation of *a* by *b* bits.
	/// - Parameters:
	/// - Parameter a: Number to multiply by the power.
	/// - Parameter b: Calculate two to the power of *b*.
	/// - Returns: The result and zero for errors.
	static public func mulpow2 <T:SignedInteger>(a: TMInt, b: T) -> TMInt {
		let r = TMInt(0)
		let _ = mp_mul_2d(&a.x, Int32(b), &r.x)
		return r
	}
	
	/// Returns the number of characters (including space for the NUL terminator) required to
	/// format *a* as a *radix* based string.
	/// - Parameters:
	/// - Parameter a: Number to be converted to a string.
	/// - Parameter radix: Radix to be used for the string.
	/// - Returns: The length of the string and zero for errors.
	static public func radixSize(a: TMInt, radix: Int) -> Int {
		var size = 0
		let _ = mp_radix_size(&a.x, Int32(radix), &size)
		return size
	}
}

// MARK: - Math Functions
extension TMInt {
	
	/// Computes √*x*. This function has been optimized over using the *n*th root.
	/// - Parameters:
	/// - Parameter x: Calculate the square root of this number.
	/// - Returns: The result and *nil* for errors.
	static public func sqrt(_ x: TMInt) -> TMInt? {
		let b: TMInt = 0
		if mp_sqrt(&x.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	/// This function computes  ⁿ√*x* such that *c n ≤ a* and *(n+1) b > a*. Will return a positive root
	/// only for even roots and return a root with the sign of the input for odd roots. For example,
	/// performing √4 will return 2 whereas ∛(−8) will return −2.  This algorithm uses the
	/// *Newton Approximation* method and will converge on the correct root fairly quickly.
	/// - Parameters:
	/// - Parameter a: Calculate the *n*th root of this number.
	/// - Parameter n: Root to be used.
	/// - Returns: The result and *nil* for errors.
	static public func root(_ a: TMInt, n: Int) -> TMInt? {
		let c: TMInt = 0
		if mp_root_n(&a.x, Int32(n), &c.x) == MP_OKAY {
			return c
		}
		return nil
	}
	
	/// This function computes  ∛*x* as a convenience instead of ``root(_:n:)`` although
	/// the same algorithm is used.
	/// - Parameters:
	/// - Parameter x: Calculate the cube root of this number.
	/// - Returns: The result and *nil* for errors.
	static public func cbrt(_ x: TMInt) -> TMInt? { root(x, n: 3) }
	
	/// This function computes *c = aᵇ*. A special case for *a = 2* evaluates more quickly.
	/// - Parameters:
	/// - Parameter a: Calculate the power of this number.
	/// - Parameter b: Raised to this exponent.
	/// - Returns: The result and *nil* for errors.
	static public func pow<T:BinaryInteger>(_ a: TMInt, b: T) -> TMInt? {
		let c: TMInt = 0
		if a == 2 {
			if mp_2expt(&c.x, Int32(b)) == MP_OKAY {
				return c
			}
		} else {
			if mp_expt_n(&a.x, Int32(b), &c.x) == MP_OKAY {
				return c
			}
		}
		return nil
	}
	
	/// A logarithm function for positive integer input *a*, base computing ⌊log*b* x⌋such that
	/// (log*b*x) b ≤ x.
	/// - Parameters:
	/// - Parameter x: Calculate the logarithm of this number.
	/// - Parameter b: Logarithm base.
	/// - Returns: The result and *nil* for errors.
	static public func log <T:SignedInteger>(_ x: TMInt, b: T) -> Int? {
		var c: Int32 = 0
		if b is Int {
			if mp_log_n(&x.x, Int32(b), &c) == MP_OKAY {
				return Int(c)
			}
		} else {
			let b = b as! TMInt
			if mp_log(&x.x, &b.x, &c) == MP_OKAY {
				return Int(c)
			}
		}
		return nil
	}
	
	/// Computes the multiplicative inverse of *a* modulo *b* and stores the result in *c* such that
	/// *a c ≡ 1 (mod b)*.
	/// - Parameters:
	/// - Parameter a: Take the inverse of this number.
	/// - Parameter b: Modulo factor.
	/// - Returns: The result and *nil* for errors.
	static public func invMod(_ a: TMInt, b: TMInt) -> TMInt? {
		let c: TMInt = 0
		if mp_invmod(&a.x, &b.x, &c.x) == MP_OKAY {
			return c
		}
		return nil
	}
	
	/// This will solve the modular equatioon *r² = n mod p* where *p* is a prime number greater
	/// than 2 (odd prime). The implementation is split for two different cases: if *p mod 4 = 3*
	/// we apply Handbook of Applied Cryptography algorithm 3.36 and compute *r* directly as
	/// *r = n \*\* (p+1)/4 mod p*; otherwise we use the Tonelli-Shanks
	/// algorithm. The function does not check the primality of parameter *p* thus it is up to the
	/// caller to assure that this parameter is a prime number. When *p* is a composite ,the function
	/// behaviour is undefined, it may even return a false-positive.
	/// - Parameters:
	/// - Parameter n: The number whose square root is desired.
	/// - Parameter p: A prime number greater than 2 (odd prime).
	/// - Returns: The result and *nil* for errors.
	static public func sqrtModPrime(_ n: TMInt, p: TMInt) -> TMInt? {
		let b = TMInt(0)
		if mp_sqrtmod_prime(&n.x, &p.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	/// Flags to modify how prime numbers are generated by ``primeRand(_:size:flags:)``.
	/// - *bbs* flag makes the prime congruent to 3 modulo 4
	/// - *safe* flag makes a prime such that (p-1)/2 == prime
	/// - *msb2* flag forces 2nd MSB to 1
	public struct PrimeFlags: OptionSet, Sendable {
		public var rawValue: Int
		
		public init(rawValue: Int) { self.rawValue = rawValue }
		
		static public let none = PrimeFlags([])
		static public let bbs  = PrimeFlags(rawValue: 0x1)
		static public let safe = PrimeFlags(rawValue: 0x2) 
		static public let msb2 = PrimeFlags(rawValue: 0x8)
	}
	
	/// Generally to ensure a number is very likely to be prime you have to perform the Miller-Rabin
	/// with at least a half-dozen or so unique bases. However, it has been proven that the probability
	/// of failure goes down as the size of the input goes up. This is why a simple function has been
	/// provided to help out.
	/// - Parameters:
	/// - Parameter size: Size of a number given in bits.
	/// - Returns: This returns the number of trials required for a low probability of failure for a
	/// given “size” expressed in bits. This comes in handy specially since larger numbers are slower
	/// to test. For example, a 512-bit number would require 18 tests for a probability of 2⁻¹⁶⁰ whereas
	/// a 1024-bit number would only require 12 tests for a probability of 2⁻¹⁹².
	static public func primeRabinMillerTrials(size: Int) -> Int {
		Int(mp_prime_rabin_miller_trials(Int32(size)))
	}
	
	/// Performs a Miller-Rabin test to the base *b* of *a*. This test is much stronger than the
	/// Fermat test and is very hard to fool (besides with Carmichael numbers). If *a* passes the
	/// test (therefore is probably prime) and returns *true*; otherwise returns *false*.
	/// - Parameters:
	/// - Parameter a: number to test for primality.
	/// - Parameter b: base to use for testing.
	/// - Returns: *true* iff *a* is probably prime.
	static public func primeMillerRabin(a: TMInt, b: TMInt) -> Bool {
		var result = false
		let _ = mp_prime_miller_rabin(&a.x, &b.x, &result)
		return result
	}
	
	/// This will perform a trial division followed by two rounds of Miller-Rabin with bases 2 and 3
	/// and a Lucas-Selfridge test. If *t* is set to a positive value *t* additional rounds of the
	/// Miller-Rabin test with random bases will be performed to allow for Fips 186.4 (vid. p. 126ff)
	/// compliance. The function ``primeRabinMillerTrials(size:)`` can be used to determine the number
	/// of rounds. It is vital that the function mp rand() has a 	cryptographically strong random
	/// number generator available. One Miller-Rabin test with a random base will be run automatically,
	/// so by setting t to a positive value this function will run *t + 1* Miller-Rabin tests with random bases.
	/// If *t* is set to a negative value, the test will run the deterministic Miller-Rabin test for the primes
	/// up to 3317044064679887385961981. That limit has to be checked by the caller.
	/// - Parameters:
	/// - Parameter a: The number to test for primality.
	/// - Parameter t: Number of iterations to test.
	/// - Returns: If *a* passes all of the tests, return *true*, otherwise *false*. If the prime
	/// 		   tests fail, a *nil* is returned.
	static public func isPrime(_ a: TMInt, t: Int) -> Bool? {
		var res = false
		if mp_prime_is_prime(&a.x, Int32(t), &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	/// Performs a Fermat primality test to the base *b*. That is it computes *ba mod a* and
	/// tests whether the value is equal to *b* or not. If the values are equal then *a* is probably
	/// prime and result is set to *true*. Otherwise result is set to *false*.
	/// - Parameters:
	/// - Parameter a: number to test for primality.
	/// - Parameter b: base to use for testing.
	/// - Returns: *true* iff *a* is probably prime.
	static public func primeFermat(_ a: TMInt, b: TMInt) -> Bool {
		var res = false
		let _ = mp_prime_fermat(&a.x, &b.x, &res)
		return res
	}
	
	/// Performs the variant of the Frobenius test as described by Paul Underwood on *n*.
	/// This reducec the set of available pseudoprimes by a very small amount: tests with large
	/// datasets (more than 1010 numbers, both randomly chosen and sequences of odd numbers
	/// with a random start point) found only 31 (thirty-one) numbers with *n* > 120 and none at
	/// all with just an additional simple check for divisors d<28.
	/// - Parameters:
	/// - Parameter n: number to test for primality.
	/// - Returns: *nil* if the number of iterations is exhausted, assumes a composite as the
	/// input and returns *true* or *false* accordingly.
	static public func primeFrobeniusUnderwood(_ n: TMInt) -> Bool? {
		var res = false
		if mp_prime_frobenius_underwood(&n.x, &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	/// Performs a strong Lucas-Selfridge test. The strong Lucas-Selfridge test together with the
	/// Rabin-Miler test with bases 2 and 3 resemble the BPSW test.
	/// - Parameters:
	/// - Parameter n: number to test for primality.
	/// - Returns: *nil* if the number of iterations is exhausted, assumes a composite as the
	/// input and returns *true* or *false* accordingly.
	static public func primeStrongLucasSelfridge(_ n: TMInt) -> Bool? {
		var res = false
		if  mp_prime_strong_lucas_selfridge(&n.x, &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	/// This finds the next prime after *a* that passes ``isPrime(_:t:)`` with *t* tests
	/// but refer to ``isPrime(_:t:)`` for details regarding the use of  the argument *t*.
	///
	/// - Parameters:
	/// - Parameter a: Find the next prime after this number according to the *bbs* argument.
	/// - Parameter t: The number of iterations to check for primality.
	/// - Parameter bbs: Set *bbs* style to one if you want only the next prime congruent  to
	///  3 mod 4; otherwise set it to zero to find any next prime.
	/// - Returns: The next prime number after *a* or *nil* in case of errors.
	static public func nextPrime(after a: TMInt, t: Int, bbs: Bool) -> TMInt? {
		let b = a
		if mp_prime_next_prime(&b.x, Int32(t), bbs) == MP_OKAY {
			return b
		}
		return nil
	}
	
	/// Generates a random prime integer with *size* digits according to the *flags*.
	/// - Parameters:
	/// - Parameter t: Number of iterations
	/// - Parameter size: The number of *mp_int* words to generate.
	/// - Parameter flags: Type of prime to produce. See ``PrimeFlags``.
	/// - Returns: The generated random prime number or *nil* in case of errors.
	static public func primeRand(_ t: Int, size: Int, flags: PrimeFlags) -> TMInt? {
		let b = TMInt(0)
		if mp_prime_rand(&b.x, Int32(t), Int32(size), Int32(flags.rawValue)) == MP_OKAY {
			return b
		}
		return nil
	}
	
	/// This computes *gˣ (mod p)* using a variable width sliding window algorithm.
	/// This function will automatically detect the fastest modular reduction technique to use
	/// during the operation. For negative values of *x* the operation is performed as
	/// *(g⁻¹ mod p)ˣ (mod p)* provided that *gcd(g, p) = 1*. This function is actually a shell
	/// around the two internal exponentiation functions. This routine will automatically detect
	/// when Barrett, Montgomery, Restricted and Unrestricted Diminished Radix based exponentiation
	/// can be used.  Generally moduli of the "restricted diminished radix" form lead to the fastest
	/// modular exponentiations. Followed by Montgomery and the other two algorithms.
	/// - Parameters:
	/// - Parameter g: Number being rasied to the *x* power.
	/// - Parameter x: The desired power.
	/// - Parameter p: Modulo to use.
	/// - Returns: The power of *g* or *nil* in case of errors.
	static public func pow(_ g: TMInt, x: TMInt, p: TMInt) -> TMInt? {
		let b: TMInt = 0
		if mp_exptmod(&g.x, &x.x, &p.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	/// Generates a random integer with *n* digits using a provided random number generator.
	/// See also ``rand(n:)`` for a generator using the system-level random number generator.
	/// - Parameters:
	/// - Parameter n: The number of *mp_int* words to generate.
	/// - Parameter generator: Random number generator compliant to the
	///  			*RandomNumberGenerator* protocol.
	/// - Returns: The generated random number.
	static public func rand<R: RandomNumberGenerator>(n: Int, using generator: inout R) -> TMInt {
		// this is a clone of the mp_rand code so we can use the Swift RandomeNumberGenerator
		var a = mp_int(int: 0)
		if n <= 0 { return .zero }
		
		// adjust size to cover all digits
		if mp_grow(&a, Int32(n)) != MP_OKAY { return .zero }
		
		// generate the required digits
		let mask = mp_digit((1<<TMInt.bitsPerDigit) - 1)
		for i in 0..<n {
			a.dp[i] = mp_digit.random(in: mp_digit.min...mp_digit.max, using: &generator) & mask
		}
		a.used = Int32(n)
		return TMInt(a)
	}
	
	/// Generates a random integer with *n* digits using the system-level random number generator.
	/// See also ``rand(n:using:)`` for a user-supplied random number generator.
	/// - Parameters:
	/// - Parameter n: The number of *mp_int* words to generate.
	/// - Returns: The generated random number.
	static public func rand(n: Int) -> TMInt {
		var r = SystemRandomNumberGenerator()
		return rand(n: n, using: &r)
	}
	
	/// Computes and returns the *d* value for the given moduli *a*.
	/// - Parameters:
	/// - Parameter a: Number to be reduced by
	/// - Returns: The calculated *d* value to be used in ``reduce2K(_:_:_:)``.
	static public func reduce2KSetup(_ a: TMInt) -> Int {
		var tmp: mp_digit = 0
		let _ = mp_reduce_2k_setup(&a.x, &tmp)
		return Int(tmp)
	}
	
	/// This will reduce *a* in place modulo *n* with the pre–computed value *d*.  This routine
	/// is slower than ``reduce(_:b:c:)`` but faster for most moduli sizes than the Montgomery
	/// reduction.
	/// - Parameters:
	/// - Parameter a: Number to be reduced, in place.
	/// - Parameter n: Modulo used for the reduction.
	/// - Parameter d: Precalculated reduction value.
	static public func reduce2K(_ a: inout TMInt, _ n: TMInt, _ d: Int) {
		let _ = mp_reduce_2k(&a.x, &n.x, mp_digit(d))
	}
	
	/// Given a modulus in *b* this produces the required *µ* value in *a*. For any given modulus
	/// this only has to be computed once.
	/// - Parameters:
	/// - Parameter a: Returns the computed *µ* value.
	/// - Parameter b: Modulus used for the reduction
	static public func reduceSetup(_ a: inout TMInt, b: TMInt) {
		let _ = mp_reduce_setup(&a.x, &b.x)
	}
	
	/// This will reduce *a* in place modulo *b* with the precomputed *µ* value in *c*, where
	/// *a* must be in the range 0 ≤ *a* \< b².
	/// - Parameters:
	/// - Parameter a: Number to be reduced, in place.
	/// - Parameter b: Modulus used for the reduction.
	/// - Parameter c: Precomputed *µ* value to be used for the reduction of *a*
	static public func reduce(_ a: inout TMInt, b: TMInt, c: TMInt) {
		let _ = mp_reduce(&a.x, &b.x, &c.x)
	}
	
	///This computes the value required for the modulus *a* and returns it. This function cannot
	/// fail and does not return any error codes. After the precomputation a reduction can be
	/// performed with the following ``drReduce``
	static public func drSetup(_ a: TMInt) -> Int {
		var d: mp_digit = 0
		let _ = mp_dr_setup(&a.x, &d)
		return Int(d)
	}
	
	/// This reduces *a* in place modulo *b* with the pre–computed value *mp*. *b* must be
	/// of a restricted diminished radix form and *a* must be in the range 0 ≤ a \<b².
	/// Diminished radix reductions are much faster than both Barrett and Montgomery reductions
	/// as they have a much lower asymptotic running time. Since the moduli are restricted this
	/// algorithm is not particularly useful for something like Rabin, RSA or BBS cryptographic
	/// purposes. This reduction algorithm is useful for Diffie-Hellman and ECC where fixed primes
	/// are acceptable. Note that, unlike Montgomery reduction, there is no normalization process.
	/// The result of this function is equal to the correct residue.
	/// - Parameters:
	/// - Parameter a: Number to be reduced, in place.
	/// - Parameter b: Modulus used for the reduction.
	/// - Parameter mp: Precomputed value to be used for the reduction of *a*
	static public func drReduce(_ a: inout TMInt, b: TMInt, mp: Int) {
		let _ = mp_dr_reduce(&a.x, &b.x, mp_digit(mp))
	}
	
	/// Creates a hash value for *self*.
	public func hash() -> UInt64 {
		var h: mp_hval = 0
		let _ = mp_hash(&x, &h)
		return h
	}
}

// MARK: - Algebraic Functions
extension TMInt {
	
	/// This finds the triple *u1/u2/u3* using the Extended Euclidean algorithm such that the
	/// following equation holds: *a·u1 + b·u2 = u3*.
	static public func extEuclid(a: TMInt, b: TMInt, u1: inout TMInt, u2: inout TMInt, u3: inout TMInt) {
		let _ = mp_exteuclid(&a.x, &b.x, &u1.x, &u2.x, &u3.x)
	}
	
	/// This returns the greatest common divisor of *a* and *b*.
	static public func gcd(a: TMInt, b: TMInt) -> TMInt {
		let c = TMInt(0)
		let _ = mp_gcd(&a.x, &b.x, &c.x)
		return c
	}
	
	/// This returns the least common multiple of *a* and *b*.
	static public func lcm(a: TMInt, b: TMInt) -> TMInt {
		let c = TMInt(0)
		let _ = mp_lcm(&a.x, &b.x, &c.x)
		return c
	}
	
	/// This returns Jacoby symbol for all of *a* and *p*.
	static public func kronecker(a: TMInt, p: TMInt) -> Int {
		var c: Int32 = 0
		let _ = mp_kronecker(&a.x, &p.x, &c)
		return Int(c)
	}
	
}

extension TMInt: CustomStringConvertible {
	
	/// overrides the default string interpolation since the default seems to
	/// ignore negative signs?
	public var description: String { toString() }
	
	fileprivate func toString(with radix: Int = 10, uppercase: Bool = true) -> String {
		var size = 0
		var written = 0
		let radix = Int32(radix)
		let _ = mp_radix_size(&x, radix, &size)
		var str = [CChar](repeating: 0, count: size+1)
		let _ = mp_to_radix(&x, &str, size, &written, radix)
		let s = String(cString: &str)
		if !uppercase { return s.lowercased() }  // default is uppercased
		return s
	}
}

extension String {
	/// overrides the default radix String conversions -- just to be consistent
	init(_ value: TMInt, radix: Int = 10, uppercase: Bool = true) {
		self = value.toString(with: radix, uppercase: uppercase)
	}
}

// MARK: - ExpressibleByIntegerLiteral
extension TMInt : ExpressibleByIntegerLiteral {

	public convenience init(integerLiteral value: StaticBigInt) {
		if value.bitWidth < Int.bitWidth {
			if value.signum() < 0 {
				let num = ~value[0] + 1
				self.init(-Int(num))
			} else {
				self.init(Int(value[0]))
			}
		} else {
			// break down into bytes and convert to mp_int
			self.init()
			let negative = value.signum() < 0
			let magnitudeBits = Swift.max(0, value.bitWidth - 1)
			let wordCount = (magnitudeBits + UInt.bitWidth - 1) / UInt.bitWidth
			let bytesPerWord = UInt.bitWidth / UInt8.bitWidth
			var bytes = [UInt8]()
			bytes.reserveCapacity(wordCount * bytesPerWord)
			
			if negative {
				var carry: UInt = 1
				for wordIndex in 0..<wordCount {
					let inverted = ~value[wordIndex]
					var (sum, overflow) = inverted.addingReportingOverflow(carry)
					for _ in 1...bytesPerWord {
						bytes.append(UInt8(sum & 0xFF)); sum >>= 8
					}
					carry = overflow ? 1 : 0
				}
				if carry > 0 { bytes.append(UInt8(carry)) }
				bytes.append(1)  // negative sign
			} else {
				for wordIndex in 0..<wordCount {
					var word = value[wordIndex]
					for _ in 1...bytesPerWord {
						bytes.append(UInt8(word & 0xFF)); word >>= 8
					}
				}
				bytes.append(0)  // positive sign
			}
			
			// turn into mp_int
			bytes.reverse() // need to be in big-endian order
			let _ = mp_from_sbin(&x, &bytes, bytes.count)
		}
	}
}

// MARK: - ExpressibleByStringLiteral
extension TMInt : ExpressibleByStringLiteral {
	
	public convenience init(_ s: String, radix: Int = 10) {
		self.init(0)
		let _ = mp_init(&x)
		let radix = Int32(radix)
		var cstr = s.cString(using: .ascii)!
		let _ = mp_read_radix(&x, &cstr, radix)
	}
	
	public convenience init(stringLiteral value: String) {
		self.init(value, radix: 10)
	}
}

