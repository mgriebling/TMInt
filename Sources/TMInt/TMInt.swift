//
//  TMInt.swift
//  TestLibTomMath
//
//  Created by Michael Griebling on 08.12.2026.
//

import Foundation
import libtommath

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
	var isZero: Bool   { x.used == 0 }
	
	/// Returns *true* iff *self* < 0.
	var isNeg: Bool    { x.sign == MP_NEG }
	
	/// Returns *true* iff *self* modulo 2 is equal to 0.
	var isEven: Bool   { x.used == 0 || (x.dp[0] & 1) == 0 }
	
	/// Returns *true* iff *self* modulo 2 is equal to 1.
	var isOdd: Bool    { !isEven }
	
	/// Returns the number of allocated *digits* in self. Note: not all digits may be used.
	var digits: Int    { Int(x.alloc) }
	
	/// Returns an *Int* representation of *self*.  If *self* is too large for an *Int*, the
	/// least significant bits are returned.
	var int: Int       { Int(mp_get_i64(&x)) }
	
	/// Returns a *UInt* representation of *self*.  If *self* is too large ,the least significant
	/// bits are returned. Negative numbers are returned in two's complement format.
	var uint: UInt	   { UInt(mp_get_mag_ul(&x)) }
	
	/// Returns a *Double* representation of *self*. If *self* has too many bits to be
	/// represented by a *Double*, the most significant bits are returned.
	var double: Double { mp_get_double(&x) }
	
	/// Returns *true* iff *self* is a perfect square.
	var isSquare: Bool {
		var isSquare: Bool = false
		let _ = mp_is_square(&x, &isSquare)
		return isSquare
	}
	
	/// Returns the number of bits contained in a *Digit* of a *TMInt* number.
	static var bitsPerDigit: Int { Int(MP_DIGIT_BIT) }
	
	/// Return a *Digit* mask encompassing all valid bits within a *Digit*.
	static var digitMask: UInt   { (1<<TMInt.bitsPerDigit) - 1 }
	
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
			let _ = mp_mul_d(&lhs.x, mp_digit(rhs), &c.x)
		} else {
			if let rhs = rhs as? TMInt {
				let _ = mp_mul(&lhs.x, &rhs.x, &c.x)
			} else {
				return lhs * rhs
			}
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
	
	/// Returns an integer from *lhs* / *rhs*.  Any remainder is discarded.
	static public func / <T:BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let c: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			let _ = mp_div_d(&lhs.x, mp_digit(rhs), &c.x, nil)
		} else {
			if let rhs = rhs as? TMInt {
				let _ = mp_div(&lhs.x, &rhs.x, &c.x, nil)
			} else {
				return lhs / rhs
			}
		}
		return c
	}
	
	static public func /= <T:BinaryInteger> (lhs: inout TMInt, rhs: T) {
		lhs = lhs / rhs
	}
	
	static public func % <T:BinaryInteger> (lhs: TMInt, rhs: T) -> TMInt {
		let c: TMInt = 0
		if rhs is Int, rhs.signum() >= 0 {
			var d: mp_digit = 0
			let _ = mp_div_d(&lhs.x, mp_digit(rhs), nil, &d)
			return TMInt(d)
		} else {
			if let rhs = rhs as? TMInt {
				let _ = mp_mod(&lhs.x, &rhs.x, &c.x)
			} else {
				return lhs % rhs
			}
		}
		return c
	}
	
	static public func %= <T:BinaryInteger> (lhs: inout TMInt, rhs: T) {
		lhs = lhs % rhs
	}
	
	static public func &= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_and(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	static public func |= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_or(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	static public func ^= (lhs: inout TMInt, rhs: TMInt) {
		var c = mp_int(int: 0)
		let _ = mp_xor(&lhs.x, &rhs.x, &c)
		lhs.x = c
	}
	static public func >>= <T: BinaryInteger> (lhs: inout TMInt, rhs: T) {
		var c = mp_int(int: 0)
		let _ = mp_signed_rsh(&lhs.x, Int32(rhs), &c)
		lhs.x = c
	}
	static public func <<= <T: BinaryInteger> (lhs: inout TMInt, rhs: T) {
		var c = mp_int(int: 0)
		let _ = mp_mul_2d(&lhs.x, Int32(rhs), &c)
		lhs.x = c
	}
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
	func isValid(bit b: Int) -> Bool {
		let limb = b / Int(MP_DIGIT_BIT)
		guard b >= 0, limb >= 0, limb < x.alloc else { return false }
		return true
	}
	
	/// Returns the *b*th bit of *self* where *true* represents a set bit and *false* represents
	/// a cleared bit.
	func get(bit b: Int) -> Bool {
		guard isValid(bit: b) else { return false }
		let (bit, limb) = getBitLimb(b)
		return x.dp[limb] & bit != 0
	}
	
	/// Sets the *b*th bit of *self*.
	func set(bit b: Int) {
		guard isValid(bit: b) else { return }
		let (bit, limb) = getBitLimb(b)
		x.dp[limb] |= bit
	}
	
	/// Toggles the *b*th bit of *self*.
	func toggle(bit b: Int) {
		guard isValid(bit: b) else { return }
		let (bit, limb) = getBitLimb(b)
		x.dp[limb] ^= bit
	}
}

// MARK: - Operations on this TMInt instance
extension TMInt {
	
	/// Returns *self* + *b*
	public func add<T: SignedInteger>(b: T) -> TMInt { self + b }
	
	/// Returns *self* − *b*
	public func sub<T: SignedInteger>(b: T) -> TMInt { self - b }
	
	/// Returns *self* × *b*
	public func mul<T: SignedInteger>(b: T) -> TMInt { self * b }
	
	/// Returns *self* / *b*
	public func div<T: SignedInteger>(b: T) -> TMInt { self / b }
	
	/// Returns *self* and *b*
	public func and(b: TMInt) -> TMInt { self & b }
	
	/// Returns *self* or *b*
	public func or(b: TMInt) -> TMInt { self | b }
	
	/// Returns *self* xor *b*
	public func xor(b: TMInt) -> TMInt { self ^ b }
	
	/// Returns 1's complement of *self*
	public func complement() -> TMInt { ~self }
	
}

// MARK: - Utility Functions
extension TMInt {
	
	/// Return *lhs* / *digit*.
	static func divDigit (lhs: inout TMInt, digit: Int) {
		var r = mp_int(int: 0)
		var d = mp_digit(0)
		let _ = mp_div_d(&lhs.x, mp_digit(digit), &r, &d)
		lhs.x = r
	}
	
	/// Returns *lhs* to the *digit* power.
	static func powDigit(lhs: TMInt, digit: Int) -> TMInt {
		let r = TMInt(0)
		let _ = mp_expt_n(&lhs.x, Int32(digit), &r.x)
		return r
	}
	
	/// Returns 2ᵇ.
	static func pow2(b: Int) -> TMInt {
		let r = TMInt(0)
		let _ = mp_2expt(&r.x, Int32(b))
		return r
	}
	
	/// Returns log(*lhs*) with base *digit*.
	static func logDigit(lhs: TMInt, digit: Int) -> Int {
		var r = Int32(0)
		let _ = mp_log_n(&lhs.x, Int32(digit), &r)
		return Int(r)
	}
	
	/// *lhs* += *digit*
	static func addDigit(lhs: inout TMInt, digit: Int) {
		var r = mp_int(int: 0)
		let _ = mp_add_d(&lhs.x, mp_digit(digit), &r)
		lhs.x = r
	}
	
	/// Returns *a* × 2ᵇ
	static func mulpow2(a: TMInt, b: Int) -> TMInt {
		let r = TMInt(0)
		let _ = mp_mul_2d(&a.x, Int32(b), &r.x)
		return r
	}
	
	/// Returns the number of characters required to represent *a* as a base *radix* number.
	static func radixSize(a: TMInt, radix: Int) -> Int {
		var size = 0
		let _ = mp_radix_size(&a.x, Int32(radix), &size)
		return size
	}
}

// MARK: - Math Functions
extension TMInt {
	
	/// Returns the √*x*.
	static public func sqrt(_ x: TMInt) -> TMInt {
		let b: TMInt = 0
		let _ = mp_sqrt(&x.x, &b.x)   // square root
		return b
	}
	
	/// Returns the  ⁿ√*x*.
	static public func root(_ x: TMInt, n: Int) -> TMInt? {
		let b: TMInt = 0
		if mp_root_n(&x.x, Int32(n), &b.x) == MP_OKAY {   // nth root
			return b
		}
		return nil
	}
	
	/// Returns the  ∛*x*.
	static public func cbrt(_ x: TMInt) -> TMInt? { root(x, n: 3) }
	
	static public func pow<T:BinaryInteger>(_ x: TMInt, y: T) -> TMInt {
		let b: TMInt = 0
		let _ = mp_expt_n(&x.x, Int32(y), &b.x)
		return b
	}
	
	static public func log(_ x: TMInt, base: TMInt) -> Int? {
		var b: Int32 = 0
		if mp_log(&x.x, &base.x, &b) == MP_OKAY {
			return Int(b)
		}
		return nil
	}
	
	static public func invMod(_ x: TMInt, mod: TMInt) -> TMInt? {
		let b: TMInt = 0
		if mp_invmod(&x.x, &mod.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	static public func sqrtModPrime(_ x: TMInt, mod: TMInt) -> TMInt? {
		let b = TMInt(0)
		if mp_sqrtmod_prime(&x.x, &mod.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	public struct PrimeFlags: OptionSet, Sendable {
		public var rawValue: Int
		
		public init(rawValue: Int) {
			self.rawValue = rawValue
		}
		
		static let none = PrimeFlags([])
		static let bbs  = PrimeFlags(rawValue: 0x1)	// Make the prime congruent to 3 modulo 4
		static let safe = PrimeFlags(rawValue: 0x2) // Make a prime such that (p-1)/2 == prime
		static let msb2 = PrimeFlags(rawValue: 0x8) // force 2nd MSB to 1
	}
	
	static public func primeRabinMillerTrials(size: Int) -> Int {
		Int(mp_prime_rabin_miller_trials(Int32(size)))
	}
	
	static public func isPrime(_ a: TMInt, t: Int) -> Bool? {
		var res = false
		if mp_prime_is_prime(&a.x, Int32(t), &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	static public func primeFrobeniusUnderwood(_ b: TMInt) -> Bool? {
		var res = false
		if mp_prime_frobenius_underwood(&b.x, &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	static public func primeStrongLucasSelfridge(_ b: TMInt) -> Bool? {
		var res = false
		if  mp_prime_strong_lucas_selfridge(&b.x, &res) == MP_OKAY {
			return res
		}
		return nil
	}
	
	static public func nextPrime(after a: TMInt, t: Int, bbs: Bool) -> TMInt? {
		let b = a
		if mp_prime_next_prime(&b.x, Int32(t), bbs) == MP_OKAY {
			return b
		}
		return nil
	}
	
	static public func primeRand(_ t: Int, size: Int, flags: PrimeFlags) -> TMInt? {
		let b = TMInt(0)
		if mp_prime_rand(&b.x, Int32(t), Int32(size), Int32(flags.rawValue)) == MP_OKAY {
			return b
		}
		return nil
	}
	
	static public func pow(_ x: TMInt, y: TMInt, mod: TMInt) -> TMInt? {
		let b: TMInt = 0
		if mp_exptmod(&x.x, &y.x, &mod.x, &b.x) == MP_OKAY {
			return b
		}
		return nil
	}
	
	static public func rand<R: RandomNumberGenerator>(digits: Int, using generator: inout R) -> TMInt {
		// this is a clone of the mp_rand code so we can use the Swift RandomeNumberGenerator
		var a = mp_int(int: 0)
		if digits <= 0 { return .zero }
		
		// adjust size to cover all digits
		if mp_grow(&a, Int32(digits)) != MP_OKAY { return .zero }
		
		// generate the required digits
		let mask = mp_digit((1<<TMInt.bitsPerDigit) - 1)
		for i in 0..<digits {
			a.dp[i] = mp_digit.random(in: mp_digit.min...mp_digit.max, using: &generator) & mask
		}
		a.used = Int32(digits)
		return TMInt(a)
	}
	
	static public func rand(digits: Int) -> TMInt {
		var r = SystemRandomNumberGenerator()
		return rand(digits: digits, using: &r)
	}
	
	static public func reduceIs2K(_ a: TMInt) -> Bool {
		mp_reduce_is_2k(&a.x)
	}
	
	static public func reduce2KSetup(_ a: TMInt) -> UInt {
		var tmp: mp_digit = 0
		let _ = mp_reduce_2k_setup(&a.x, &tmp)
		return UInt(tmp)
	}
	
	static public func reduce2K(_ a: TMInt, _ b: TMInt, _ d: UInt) -> TMInt {
		let r = a
		let _ = mp_reduce_2k(&r.x, &b.x, mp_digit(d))
		return r
	}
	
	func hash() -> UInt64 {
		var h: mp_hval = 0
		let _ = mp_hash(&x, &h)
		return h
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

//extension TMInt: Codable {
//	
//	public func encode(to encoder: any Encoder) throws {
//		
//	}
//	
//	public convenience init(from decoder: any Decoder) throws {
//		
//	}
//}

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
			var bytes = [UInt8]()
			bytes.reserveCapacity(wordCount * (UInt.bitWidth / 8))
			
			if negative {
				var carry: UInt = 1
				for wordIndex in 0..<wordCount {
					let inverted = ~value[wordIndex]
					var (sum, overflow) = inverted.addingReportingOverflow(carry)
					for _ in 1...4 {
						bytes.append(UInt8(sum & 0xFF)); sum >>= 8
					}
					carry = overflow ? 1 : 0
				}
				if carry > 0 { bytes.append(UInt8(carry)) }
				bytes.append(1)  // negative sign
			} else {
				for wordIndex in 0..<wordCount {
					var word = value[wordIndex]
					for _ in 1...4 {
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

