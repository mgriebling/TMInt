//
//  TMInt.swift
//  TestLibTomMath
//
//  Created by Michael Griebling on 08.12.2026.
//

import Foundation
import libtommath

extension mp_int {
	
	init(int: Int) {
		self = mp_int()
		let _ = mp_init(&self) // allocate memory for extended integer digits
	}
}

// extension String

final public class TMInt: SignedInteger { // Codable, Sendable TBD
	/// extended integer storage
	var x = mp_int(int: 0)

	var isZero: Bool { x.used == 0 }
	var isNeg: Bool  { x.sign == MP_NEG }
	var isEven: Bool { x.used == 0 || (x.dp[0] & 1) == 0 }
	var isOdd: Bool  { !isEven }
	
	public init(_ int: Int = 0) { mp_set_i64(&x, Int64(int)) }
	
	/// deallocates internal storage for mp\_int
	deinit { mp_clear(&x) }  // clear allocated memory
	
	// MARK: - Hashable compliance
	public func hash(into hasher: inout Hasher) {
		// allocate space for bytes
		let numBytes = mp_sbin_size(&x)
		var bytes = [UInt8](repeating: 0, count: numBytes)
		var written: Int = 0
		
		// get bytes in self
		let _ = mp_to_sbin(&x, &bytes, numBytes, &written)
		hasher.combine(bytes)
	}
	
	init(_ s: mp_int) { self.x = s }
	
	// MARK: - Numeric & SignedNumeric
	public var magnitude: TMInt {
		let b: TMInt = 0
		let _ = mp_abs(&x, &b.x)
		return b
	}
	
	public convenience init?<T: BinaryInteger>(exactly source: T) {
		guard let exact = Int(exactly: source) else { return nil }
		self.init(exact)
	}
	
	static public func + (lhs: TMInt, rhs: TMInt) -> TMInt {
		let c: TMInt = 0
		let _ = mp_add(&lhs.x, &rhs.x, &c.x)
		return c
	}
	
	static public func - (lhs: TMInt, rhs: TMInt) -> TMInt {
		let c: TMInt = 0
		let _ = mp_sub(&lhs.x, &rhs.x, &c.x)
		return c
	}
	
	static public func * (lhs: TMInt, rhs: TMInt) -> TMInt {
		let c: TMInt = 0
		let _ = mp_mul(&lhs.x, &rhs.x, &c.x)
		return c
	}
	
	static public func *= (lhs: inout TMInt, rhs: TMInt) { lhs = lhs * rhs }
	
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
		self.init(Int(source))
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
	
	static public func / (lhs: TMInt, rhs: TMInt) -> TMInt {
		let c: TMInt = 0  // lhs div rhs
		let _ = mp_div(&lhs.x, &rhs.x, &c.x, nil)
		return c
	}
	static public func /= (lhs: inout TMInt, rhs: TMInt) { lhs = lhs / rhs }
	static public func % (lhs: TMInt, rhs: TMInt) -> TMInt {
		let c: TMInt = 0  // lhs mod rhs
		let _ = mp_div(&lhs.x, &rhs.x, nil, &c.x)
		return c
	}
	static public func %= (lhs: inout TMInt, rhs: TMInt) { lhs = lhs % rhs }
	
	static public func &= (lhs: inout TMInt, rhs: TMInt) {
		let _ = mp_and(&lhs.x, &rhs.x, &lhs.x)
	}
	static public func |= (lhs: inout TMInt, rhs: TMInt) {
		let _ = mp_or(&lhs.x, &rhs.x, &lhs.x)
	}
	static public func ^= (lhs: inout TMInt, rhs: TMInt) {
		let _ = mp_xor(&lhs.x, &rhs.x, &lhs.x)
	}
	static public func >>= <RHS: BinaryInteger>(lhs: inout TMInt, rhs: RHS) {
		let _ = mp_signed_rsh(&lhs.x, Int32(rhs), &lhs.x)
	}
	static public func <<= <RHS: BinaryInteger>(lhs: inout TMInt, rhs: RHS) {
		let _ = mp_mul_2d(&lhs.x, Int32(rhs), &lhs.x)
	}
	static public prefix func ~ (x: TMInt) -> TMInt {
		let b: TMInt = 0
		let _ = mp_complement(&x.x, &b.x)
		return b
	}
	
	static public func == (lhs: TMInt, rhs: TMInt) -> Bool {
		mp_cmp(&lhs.x, &rhs.x) == MP_EQ
	}
	static public func < (lhs: TMInt, rhs: TMInt) -> Bool {
		mp_cmp(&lhs.x, &rhs.x) == MP_LT
	}
}

// MARK: - Math Functions
extension TMInt {
	
	static public func sqrt(_ x: TMInt) -> TMInt {
		let b: TMInt = 0
		let _ = mp_sqrt(&x.x, &b.x)   // square root
		return b
	}
	
	static public func cbrt(_ x: TMInt) -> TMInt {
		let b: TMInt = 0
		let _ = mp_root_n(&x.x, 3, &b.x)   // cube root
		return b
	}
	
	static public func pow<T:BinaryInteger>(_ x: TMInt, y: T) -> TMInt {
		let b: TMInt = 0
		let _ = mp_expt_n(&x.x, Int32(y), &b.x)
		return b
	}
	
	static public func pow(_ x: TMInt, y: TMInt, mod: TMInt) -> TMInt? {
		let b: TMInt = 0
		if mp_exptmod(&x.x, &y.x, &mod.x, &b.x) == MP_OKAY {
			return b
		}
		return nil  // error actually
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
			} else {
				for wordIndex in 0..<wordCount {
					var word = value[wordIndex]
					for _ in 1...4 {
						bytes.append(UInt8(word & 0xFF)); word >>= 8
					}
				}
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

