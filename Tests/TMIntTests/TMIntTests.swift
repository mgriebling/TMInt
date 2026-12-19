import Foundation
import Testing
@testable import TMInt

struct FunctionTests {
	
	@Test func exampleTests() async throws {
		let n1 = 12_345_678
		let n2 = 10_000
		let n2root = 100
		
		let tenK = String(n2)
		let a = TMInt(tenK)
		let d = TMInt(n1)
		
		print("d = \(d), words = \(d.words)")
		let b = TMInt.sqrt(a)!
		let c = a + d
		print("\(a) + \(d) = \(c)")
		#expect(c == (n1 + n2))
		
		let s = String(b)
		let s2 = String(a)
		#expect(s2 == tenK)
		#expect(s == String(n2root))
		print("sqrt(\(s2)) = \(s)")
		
		// calculate a factorial
		let n: TMInt = 100
		let r = (1...n).reduce(1, *)
		print("\(n)! = \(r)")
	}
	
	@Test func bitTests() async throws {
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
	}
	
	@Test func trivialTests() async throws {
		// translated from original 'test.c'
		/* a: 0->5 */
		var a = TMInt(5)
		
		/* a: 5-> b: -5 */
		var b = -a
		#expect(a > b)
		#expect(b < a)
		#expect(b.isNeg)
		
		/* a: 5-> a: -5 */
		a = -a
		#expect(b == a)
		#expect(a.isNeg)
		
		/* a: -5-> b: 5 */
		b = a.magnitude
		#expect(!b.isNeg)
		
		/* a: -5-> b: -4 */
		b = a + 1
		#expect(b.isNeg)
		#expect(b == -4)
		#expect(b.magnitude == 4)
		
		/* a: -5-> b: 1 */
		b = a + 6
		#expect(b == 1)
		
		/* a: -5-> a: 1 */
		a += 6
		#expect(a == 1)
		a = 0
		
		/* a: 0-> a: 6 */
		a += 6
		#expect(a == 6)
		
		a = 42; b = 1
		b = -b
		var c: TMInt = 1
		var d = TMInt.pow(a, x: b, p: c)
		#expect(d == 0)
		
		c = 7
		#expect(TMInt.pow(a, x: b, p: c) == nil)
		
		/* Check if exptmod(n, 0, 1) == 1 */
		b = 0
		d = TMInt.pow(a, x: b, p: c)
		#expect(d == 1)
		
		#expect(a.isEven != a.isOdd)
	}
	
	@Test func hashTests() async throws {
		let hvals : [UInt64] = [
			0xaf63bd4c8601b7df,
			0xdb090f8a5cd75210,
			0xabae35c7872c107d,
			0xfec74888bcef5fcd,
			0x27ba96030abceda5
		]
		let input: [String] = [
			"0",
			"///////////////////////////////////////////////////////////////////",
			"4n9cbk886QtLQmofprid3l2Q0GD8Yv979Lh8BdZkFE8g2pDUUSMBET/+M/YFyVZ3mBp",
			"5NlgzHhmIX05O5YoW5yW5reAlVNtRAlIcN2dfoATnNdc1Cw5lHZUTwNthmK6/ZLKfY6",
			"3gweiHDX+ji5utraSe46IJX+uuh7iggs63xIpMP5MriU4Np+LpHI5are8RzS9pKh9xP"
		]
		var a = TMInt(0)
		
		for i in 0..<input.count {
			a = TMInt(input[i], radix: 64)
			let hash = a.hash()
			#expect(hash == hvals[i])
		}
	}
	
	@Test func sqrtTests() async throws {
		for _ in 0..<1000 {
			let n = Int.random(in: 1...16)
			let a = TMInt.rand(n: n)
			let b = TMInt.sqrt(a)
			let c = TMInt.root(a, n: 2)
			#expect(b == c)
		}
	}
	
	@Test func isSquare() async throws {
		/* Domain is x ⋲ 𝐙 : x ≤ 0 */
		let a = TMInt(-1)
		#expect(!a.isSquare)
		
		/* Zero is a perfect square */
		#expect(TMInt.zero.isSquare)
		
		for _ in 0..<1000 {
			/* test isSquare for false negatives */
			let n = Int.random(in: 0...7) + 1
			var a = TMInt.rand(n: n)
			a = a * a
			#expect(a.isSquare)
			
			/* test for false positives */
			a += 1
			#expect(!a.isSquare)
		}
	}
	
	@Test func intTests() async throws {
		
		@discardableResult
		func check(_ a: inout TMInt, _ b: Int) -> Bool {
			a = TMInt(b)
			return a.int == b
		}
		
		var a = TMInt()
		#expect(check(&a, 0))
		#expect(check(&a, -1))
		#expect(check(&a, 1))
		#expect(check(&a, Int.min))
		#expect(check(&a, Int.max))
		
		for _ in 0..<1000 {
			let b = Int.random(in: Int.min...Int.max)
			#expect(check(&a, b))
		}
	}
	
	@Test func randTests() async throws {
		struct GenOnes : RandomNumberGenerator {
			func next() -> UInt64 { UInt64.max }
		}
		
		var genOnes = GenOnes()
		for n in 1..<1024 {
			var a = TMInt.rand(n: n, using: &genOnes)
			a += 1
			let b = a >> (n * TMInt.bitsPerDigit)
			#expect(b == 1)
		}
	}
	
	@Test func kroneckerTests() async throws {
		struct Kronecker {
			let n: Int
			let c: [Int]
		}
		let k: [Kronecker] = [	/*-10, -9, -8, -7,-6, -5, -4, -3, -2, -1, 0, 1,  2,  3, 4,  5,  6,  7,  8, 9, 10*/
			Kronecker(n: -10, c: [  0, -1,  0, -1, 0,  0,  0,  1,  0, -1, 0, 1,  0, -1, 0,  0,  0,  1,  0, 1,  0]),
			Kronecker(n:  -9, c: [ -1,  0, -1,  1, 0, -1, -1,  0, -1, -1, 0, 1,  1,  0, 1,  1,  0, -1,  1, 0,  1]),
			Kronecker(n:  -8, c: [  0, -1,  0,  1, 0,  1,  0, -1,  0, -1, 0, 1,  0,  1, 0, -1,  0, -1,  0, 1,  0]),
			Kronecker(n:  -7, c: [  1, -1, -1,  0, 1,  1, -1,  1, -1, -1, 0, 1,  1, -1, 1, -1, -1,  0,  1, 1, -1]),
			Kronecker(n:  -6, c: [  0,  0,  0, -1, 0, -1,  0,  0,  0, -1, 0, 1,  0,  0, 0,  1,  0,  1,  0, 0,  0]),
			Kronecker(n:  -5, c: [  0, -1,  1, -1, 1,  0, -1, -1,  1, -1, 0, 1, -1,  1, 1,  0, -1,  1, -1, 1,  0]),
			Kronecker(n:  -4, c: [  0, -1,  0,  1, 0, -1,  0,  1,  0, -1, 0, 1,  0, -1, 0,  1,  0, -1,  0, 1,  0]),
			Kronecker(n:  -3, c: [ -1,  0,  1, -1, 0,  1, -1,  0,  1, -1, 0, 1, -1,  0, 1, -1,  0,  1, -1, 0,  1]),
			Kronecker(n:  -2, c: [  0, -1,  0,  1, 0,  1,  0, -1,  0, -1, 0, 1,  0,  1, 0, -1,  0, -1,  0, 1,  0]),
			Kronecker(n:  -1, c: [ -1, -1, -1,  1, 1, -1, -1,  1, -1, -1, 1, 1,  1, -1, 1,  1, -1, -1,  1, 1,  1]),
			Kronecker(n:   0, c: [  0,  0,  0,  0, 0,  0,  0,  0,  0,  1, 0, 1,  0,  0, 0,  0,  0,  0,  0, 0,  0]),
			Kronecker(n:   1, c: [  1,  1,  1,  1, 1,  1,  1,  1,  1,  1, 1, 1,  1,  1, 1,  1,  1,  1,  1, 1,  1]),
			Kronecker(n:   2, c: [  0,  1,  0,  1, 0, -1,  0, -1,  0,  1, 0, 1,  0, -1, 0, -1,  0,  1,  0, 1,  0]),
			Kronecker(n:   3, c: [  1,  0, -1, -1, 0, -1,  1,  0, -1,  1, 0, 1, -1,  0, 1, -1,  0, -1, -1, 0,  1]),
			Kronecker(n:   4, c: [  0,  1,  0,  1, 0,  1,  0,  1,  0,  1, 0, 1,  0,  1, 0,  1,  0,  1,  0, 1,  0]),
			Kronecker(n:   5, c: [  0,  1, -1, -1, 1,  0,  1, -1, -1,  1, 0, 1, -1, -1, 1,  0,  1, -1, -1, 1,  0]),
			Kronecker(n:   6, c: [  0,  0,  0, -1, 0,  1,  0,  0,  0,  1, 0, 1,  0,  0, 0,  1,  0, -1,  0, 0,  0]),
			Kronecker(n:   7, c: [ -1,  1,  1,  0, 1, -1,  1,  1,  1,  1, 0, 1,  1,  1, 1, -1,  1,  0,  1, 1, -1]),
			Kronecker(n:   8, c: [  0,  1,  0,  1, 0, -1,  0, -1,  0,  1, 0, 1,  0, -1, 0, -1,  0,  1,  0, 1,  0]),
			Kronecker(n:   9, c: [  1,  0,  1,  1, 0,  1,  1,  0,  1,  1, 0, 1,  1,  0, 1,  1,  0,  1,  1, 0,  1]),
			Kronecker(n:  10, c: [  0,  1,  0, -1, 0,  0,  0,  1,  0,  1, 0, 1,  0,  1, 0,  0,  0, -1,  0, 1,  0])
		]
		
		var a = TMInt(0)
		var b = TMInt(1)
		let i = TMInt.kronecker(a: a, p: b)
		#expect(i == 1)
		
		for cnt in 0..<k.count {
			a = TMInt(k[cnt].n)
			for m in -10...10 {
				b = TMInt(m)
				let i = TMInt.kronecker(a: a, p: b)
				#expect(i == k[cnt].c[m+10])
			}
		}
	}
	
	@Test func complementTests() async throws {
		for _ in 0..<1000 {
			var l = Int.random(in: Int.min...Int.max)
			let a = TMInt(l)
			let b = ~a
			l = ~l
			let c = TMInt(l)
			#expect(b == c)
		}
	}
	
	@Test func shiftTests() async throws {
		for _ in 0..<1000 {
			let l = Int.random(in: Int.min...Int.max)
			let a = TMInt(l)
			let em = Int.random(in: 0..<32)
			let d = TMInt(l >> em)
			let b = a >> em
			#expect(b == d)
		}
	}
	
	@Test func xorTests() async throws {
		for _ in 0..<1000 {
			let l = Int.random(in: Int.min...Int.max)
			let a = TMInt(l)
			let em = Int.random(in: Int.min...Int.max)
			let b = TMInt(em)
			let d = TMInt(l ^ em)
			let c = a ^ b
			#expect(c == d)
		}
	}
	
	@Test func orTests() async throws {
		for _ in 0..<1000 {
			let l = Int.random(in: Int.min...Int.max)
			let a = TMInt(l)
			let em = Int.random(in: Int.min...Int.max)
			let b = TMInt(em)
			let d = TMInt(l | em)
			let c = a | b
			#expect(c == d)
		}
	}
	
	@Test func andTests() async throws {
		for _ in 0..<1000 {
			let l = Int.random(in: Int.min...Int.max)
			let a = TMInt(l)
			let em = Int.random(in: Int.min...Int.max)
			let b = TMInt(em)
			let d = TMInt(l & em)
			let c = a & b
			#expect(c == d)
		}
	}
	
	@Test func invModTests() async throws {
		let results: [[Int]] =
		/* Table generated with Pari/GP

		   for(i=-10,10,
			  k=0;
			  d=0;
			  printf("      {");
			  for(j=-10,10,
				 iferr(
					printf(lift(Mod(1/i, j)) ", "),
					k,
					printf("-1, "))
			  );
			  print("},")
		   )
		 
		 Changes to the output: replaced j < 1 with -1 for now and added the result of 0^(-1) mod (1)
		 
		 j = -10, -9, -8, -7, -6, -5, -4, -3, -2, -1,  0,  1,  2,  3,  4,  5,  6,  7,  8,  9, 10 */
		
		[
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  2, -1, -1, -1,  2, -1,  8, -1 ], /* i = -10 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1, -1,  3,  1, -1,  3,  7, -1,  1 ], /* -9 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  1, -1,  3, -1,  6, -1,  1, -1 ], /* -8 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  2,  1,  2,  5, -1,  1,  5,  7 ], /* -7 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1, -1, -1,  4, -1,  1, -1, -1, -1 ], /* -6 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  1,  3, -1,  1,  4,  3,  7, -1 ], /* -5 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  2, -1,  1, -1,  5, -1,  2, -1 ], /* -4 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1, -1,  1,  3, -1,  2,  5, -1,  3 ], /* -3 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  1, -1,  2, -1,  3, -1,  4, -1 ], /* -2 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  2,  3,  4,  5,  6,  7,  8,  9 ], /* -1 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1, -1, -1, -1, -1, -1, -1, -1, -1 ], /*  0 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  1,  1,  1,  1,  1,  1,  1,  1 ], /*  1 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  2, -1,  3, -1,  4, -1,  5, -1 ], /*  2 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1, -1,  3,  2, -1,  5,  3, -1,  7 ], /*  3 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  1, -1,  4, -1,  2, -1,  7, -1 ], /*  4 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  2,  1, -1,  5,  3,  5,  2, -1 ], /*  5 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1, -1, -1,  1, -1,  6, -1, -1, -1 ], /*  6 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1,  1,  3,  3,  1, -1,  7,  4,  3 ], /*  7 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  2, -1,  2, -1,  1, -1,  8, -1 ], /*  8 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0,  1, -1,  1,  4, -1,  4,  1, -1,  9 ], /*  9 */
			[-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,  0, -1,  1, -1, -1, -1,  5, -1,  1, -1 ]  /* 10 */
		]
		
		/* mp_invmod corner-case of https://github.com/libtom/libtommath/issues/118 */
		let a_ = "47182BB8DF0FFE9F61B1F269BACC066B48BA145D35137D426328DC3F88A5EA44"
		let b_ = "FFFFFFFEFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00000000FFFFFFFFFFFFFFFF"
		let should_ = "0521A82E10376F8E4FDEF9A32A427AC2A0FFF686E00290D39E3E4B5522409596"
		
		let a = TMInt(a_, radix: 16)
		let b = TMInt(b_, radix: 16)
		let c = TMInt(should_, radix: 16)
		let d = TMInt.invMod(a, b: b)
		#expect(c == d)
		
		/* Some small general tests https://github.com/libtom/libtommath/issues/534 */
		for i in -10..<11 {
			for j in -10..<11 {
				let a = TMInt(i)
				let b = TMInt(j)
				let c = TMInt.invMod(a, b: b)
				let r = results[i+10][j+10]
				if let c {
					#expect(c == r)
				} else {
					#expect(r == -1)
				}
			}
		}
	}
	
	@Test func getUIntTests() async throws {
		for i in 0..<UInt.bitWidth-1 {
			var t = (UInt(1) << (i+1)) - 1
			if t == 0 { t = ~0 }
			// print(" t = 0x\(String(t, radix: 16)), i = \(i)")
			repeat {
				let a = TMInt(t)
				let s = a.uint
				#expect(s == t)
				t <<= 1
			} while t != 0
		}
	}
	
	@Test func doubleTests() async throws {
		let zero = 0.0
		
		#expect(TMInt(exactly: +1.0/zero) == nil)
		#expect(TMInt(exactly: -1.0/zero) == nil)
		#expect(TMInt(exactly: +0.0/zero) == nil)
		#expect(TMInt(exactly: -0.0/zero) == nil)
		
		for _ in 0..<1000 {
			let tmp = Int.random(in: Int.min...Int.max)
			let dbl = Double(tmp) * Double(Int.random(in: Int.min...Int.max)) + 1
			var a = TMInt(dbl)
			#expect(dbl == a.double)
			a = TMInt(-dbl)
			#expect(-dbl == a.double)
		}
	}
	
	@Test func sqrtModPrimeTests() async throws {
		struct SqrtMod {
			let p: Int
			let n: Int
			let r: Int
		}
		
		let sqrtmod = [
			SqrtMod(p:   5, n: 14, r:  3), /* 5 \cong 1 (mod 4) */
			SqrtMod(p:   7, n:  9, r:  4), /* 7 \cong 3 (mod 4) */
			SqrtMod(p: 113, n:  2, r: 62)  /* 113 \cong 1 (mod 4) */
		]
		
		/* r^2 = n (mod p) */
		for i in 0..<sqrtmod.count {
			let p = TMInt(sqrtmod[i].p)
			let n = TMInt(sqrtmod[i].n)
			if let c = TMInt.sqrtModPrime(n, p: p) {
				#expect(c == sqrtmod[i].r)
			} else {
				#expect(Bool(false), "Invalid result")
			}
		}
		
		/* Check handling of wrong input */
		#expect(TMInt.sqrtModPrime(2, p: 25) == nil)
		#expect(TMInt.sqrtModPrime(45, p: 3) == nil)
	}
	
	@Test func readRadixTests() async throws {
		let n = "123456"
		let m = "-" + n
		var a = TMInt(n, radix: 10)
		var buf = String(a, radix: 10)
		#expect(buf == n)
		
		a = TMInt(m, radix: 10)
		buf = String(a, radix: 10)
		#expect(buf == m)
		
		a = TMInt("0", radix: 10)
		buf = String(a, radix: 10)
		#expect(buf == "0")
	}
	
	@Test func countLSBTests() async throws {
		var a = TMInt(1)
		for ix in 0..<1024 {
			#expect(a.trailingZeroBitCount == ix)
			a *= 2
		}
	}
	
	@Test func primeRandTests() async throws {
		/* test for size */
		for ix in 10..<128 {
			let flags = Bool.random() ? .none : TMInt.PrimeFlags.msb2
			if let a = TMInt.primeRand(8, size: ix, flags: flags) {
				#expect(a.bitWidth == ix)
			} else {
				#expect(Bool(false), "Invalid arguments!")
			}
		}
	}
	
	@Test func drReduceTests() async throws {
		// Test the DR reduction
		for cnt in 2..<32 {
			let a = TMInt(0)
			a.grow(to: cnt)
			a.zero()
			for ix in 1..<cnt {
				a.x.dp[ix] = UInt64(TMInt.digitMask)
			}
			a.x.used = Int32(cnt)
			a.x.dp[0] = 3
			
			var b = TMInt.rand(n: cnt-1)
			var c = b
			
			var rr = 0
			repeat {
				b *= b		// square b
				b.inc()		// + 1
				c = b
				b %= a
				let mp = TMInt.drSetup(a)
				TMInt.drReduce(&c, b: a, mp: mp)
				#expect(b == c)
				rr += 1
			} while rr < 500
		}
	}
	
	@Test func codableTest() async throws {
		// Round-trip testing
		let s: TMInt = "12345678901234567890123456789012345678901234567890"
		let a: TMInt =  12345678901234567890123456789012345678901234567890
		#expect(a == s)
		let encodedA = try JSONEncoder().encode(a)
		let decoded = try JSONDecoder().decode(TMInt.self, from: encodedA)
		// print("a = \(a), decoded = \(decoded)")
		#expect(decoded == a)
	}
	
	@Test func isPrimeTests() async throws {
		/* strong Miller-Rabin pseudoprime to the first 200 primes (F. Arnault) */
		print("Testing mp_prime_is_prime()with Arnault's pseudoprime 803...901");
		var a = TMInt("91xLNF3roobhzgTzoFIG6P13ZqhOVYSN60Fa7Cj2jVR1g0k89zdah" +
					  "O9/kAiRprpfO1VAp1aBHucLFV/qLKLFb+zonV7R2Vxp1K13ClwUXSt" +
					  "pV0oxTNQVjwybmFb5NBEHImZ6V7P6+udRJuH8VbMEnS0H8/pSqQrg8" +
					  "2OoQQ2fPpAk6G1hkjqoCv5s/Yr", radix: 64)
		#expect(TMInt.isPrime(a, t: TMInt.primeRabinMillerTrials(size: a.bitWidth)) == false)
		
		/* About the same size as Arnault's pseudoprime but certified prime */
		a = TMInt.mulpow2(a: 1, b: 1119) + 53
		if let ok = TMInt.isPrime(a, t: TMInt.primeRabinMillerTrials(size: a.bitWidth)) {
			#expect(ok)
		} else {
			#expect(Bool(false), "Prime test failed")
		}
		
		for ix in 16..<128 {
			let flags = ((Bool.random() ? .none : TMInt.PrimeFlags.msb2).union(.safe))
			if let a = TMInt.primeRand(8, size: ix, flags: flags) {
				#expect(a.bitWidth == ix)
				
				/* let's see if it's really a safe prime */
				let b: TMInt = (a - 1) / 2
				if let ok = TMInt.isPrime(b, t: TMInt.primeRabinMillerTrials(size: b.bitWidth)) {
					#expect(ok)
					let fu = TMInt.primeFrobeniusUnderwood(b)
					#expect(fu == true)
				} else {
					#expect(Bool(false), "Prime test failed")
				}
			} else {
				#expect(Bool(false), "Prime test failed")
			}
		}
		
		/* Check regarding problem #143 */
		// FIXME: Not sure why this is failing as "not a prime"?
		//	a = TMInt("FFFFFFFFFFFFFFFFC90FDAA22168C234C4C6628B80DC1CD129024E088A" +
		//			  "67CC74020BBEA63B139B22514A08798E3404DDEF9519B3CD3A431B302B" +
		//			  "0A6DF25F14374FE1356D6D51C245E485B576625E7EC6F44C42E9A63A36" +
		//			  "0FFFFFFFFFFFFFFFF", radix: 16)
		//	if let ok = TMInt.primeStrongLucasSelfridge(a) {
		//		#expect(ok == true, "Prime \(a) is not a prime")
		//	} else {
		//		#expect(Bool(false), "Prime test failed")
		//	}
	}
	
	@Test func nextPrimeTests() async throws {
		// edge cases
		var a = TMInt.nextPrime(after: 0, t: 5, bbs: false)
		#expect(a == 2)
		
		a = TMInt.nextPrime(after: 0, t: 5, bbs: true)
		#expect(a == 3)
		
		a = TMInt.nextPrime(after: 2, t: 5, bbs: false)
		#expect(a == 3)
		
		a = TMInt.nextPrime(after: 2, t: 5, bbs: true)
		#expect(a == 3)
		
		a = TMInt.nextPrime(after: 8, t: 5, bbs: true)
		#expect(a == 11)
		
		/* 2^300 + 157 is a 300 bit large prime to guarantee a multi-limb bigint */
		var b = TMInt.mulpow2(a: 1, b: 300) + 157
		a = b
		
		/* 2^300 + 385 is the next prime */
		b += 228
		a = TMInt.nextPrime(after: a!, t: 5, bbs: false)
		#expect(a == b)
		
		/* Use another temporary variable or recompute? Mmh... */
		a = TMInt.mulpow2(a: 1, b: 300) + 157
		b = a!
		
		/* 2^300 + 631 is the next prime congruent to 3 mod 4*/
		b += 474
		a = TMInt.nextPrime(after: a!, t: 5, bbs: true)
		#expect(a == b)
	}
	
	@Test func montgomeryReduceTests() async throws {
		// FIXME: Implement Montgomery interface
//		for i in 1...10 {
//			var digits = i
//			if i == 10 { digits = 1000 }
//			for n in 0..<1000 {
//				let a = TMInt.rand(n: i)
//				a.x.dp[0] |= 1
//				
//				// see if R is correct
//			}
//		}
	}
	
	@Test func reduce2KTests() async throws {
		/* Algorithm as implemented does not work if the least significant digit is zero */
//		let mask = (1<<TMInt.bitsPerDigit) - 1
//		var a = TMInt.pow2(b: 100)
//		a -= 1
//		a -= TMInt(mask)
//		#expect(TMInt.reduceIs2K(a) == false)
//
//		for cnt in 3...128 {
//			a = TMInt.pow2(b: cnt) - 2  /* a = 2**cnt - 2 */
//			let tmp = TMInt.reduce2KSetup(a)
////		   printf("\r %4d bits", cnt);
////		   printf("(%d)", mp_reduce_is_2k(&a));
////		   DO(mp_reduce_2k_setup(&a, &tmp));
////		   printf("(%lu)", (unsigned long) tmp);
//			for ix in 0..<1000 {
////			  if (!(ix & 127)) {
////				 printf(".");
////				 fflush(stdout);
////			  }
//				var b = TMInt.rand(digits: ((cnt / TMInt.bitsPerDigit) + 1) * 2)
//				var c = b
//				c = a % c
//				b = TMInt.reduce2K(b, a, 2)
//				#expect(c == b)
////			  DO(mp_rand(&b, ((cnt / MP_DIGIT_BIT) + 1) * 2));
////			  DO(mp_copy(&c, &b));
////			  DO(mp_mod(&c, &a, &c));
////			  DO(mp_reduce_2k(&b, &a, 2u));
////			  EXPECT(mp_cmp(&c, &b) == MP_EQ);
//		   }
//		}
	}
	
	@Test func lognTests() async throws {
		/* stripped down version of mp_radix_size. The faster version can be off by up to +3  */
		func s_rs(_ a: TMInt, _ radix: Int, _ size: inout Int) {
			size = 0
			if a.isZero {
				size = 2
				return
			}
			if radix == 2 {
				size = a.bitWidth + 1
				return
			}
			var t = a.magnitude
			var digs = 0
			while !t.isZero {
				TMInt.divDigit(lhs: &t, digit: radix)
				digs += 1
			}
			size = digs + 1
		}
		
		var a = TMInt(42)
		#expect(TMInt.log(a, b: 0) == nil)
		#expect(TMInt.log(a, b: 1) == nil)
		#expect(TMInt.log(0, b: 2) == nil)
		#expect(TMInt.log(0, b: 3) == nil)
		
		for base in 2...3 {
			for d in 1..<4 {
				#expect(TMInt.log(TMInt(d), b: base) == (d < base ? 0 : 1))
			}
		}
		
		/*
		 bases 2..64 with "a" a random large constant.
		 The range of bases tested allows to check with
		 radix_size.
		 */
		a = TMInt.rand(n: 10)
		var size = 0
		for base in 2..<65 {
			let lb = TMInt.log(a, b: base)
			s_rs(a, base, &size)
			size -= 2
			#expect(lb == size)
		}
		
		/*
		 bases 2..64 with "a" a small constant and a small exponent "n" to test
		 in the range a^n - 10 .. a^n + 10. That will check the correction loops
		 and the test for perfect power.
		 For simplicity a = base and n = 23 (64^23 == 2^138 > 2^128)
		 */
		for base in 2..<65 {
			a = TMInt(base)
			a = TMInt.pow(a, b: 23)!
			a -= 10
			for _ in 0..<20 {
				let lb = TMInt.log(a, b: base)
				s_rs(a, base, &size)
				size -= 2
				#expect(lb == size)
				a += 1
			}
		}
		
		/* Test base upper edgecase with base = UINT32_MAX and
		 number = (UINT32_MAX/2)*UINT32_MAX^10  */
		let max = Int(Int32.max) // FIXME: to support larger maximums like Int.max
		a = TMInt(max)
		a = TMInt.pow(a, b: 10)! + max/2
		// TMInt.add(lhs: a, digit: max/2)
		let lb = TMInt.log(a, b: max)
		#expect(lb == 10)
	}
	
	@Test func logTests() async throws {
		/* The small values got tested above for mp_log_n already, leaving the big stuff
		 with bases larger than INT_MAX.
		 */
		
		/* Edgecases a^b and -1+a^b (floor(log_2(256^129)) = 1032) */
		for i in 2..<10 {
			let a = TMInt(i)
			for j in 2..<(i/2)+1 {
				var bn = TMInt.pow(a, b: j)!
				
				/* i^j a perfect power */
				let lb = TMInt.log(bn, b: a)!
				let t = TMInt.pow(a, b: lb)
				#expect(t == bn)
				
				// -1 + i^j
				bn -= 1
				let lb2 = TMInt.log(bn, b: a)!
				#expect(lb == (lb2+1))
			}
		}
		
		/* Random a, base */
		for i in 1..<256 {
			var a = TMInt(0)
			var base = TMInt(0)
			repeat {
				a = TMInt.rand(n: i)
			} while a < 2
			for j in 1..<(i/2)+1 {
				repeat {
					base = TMInt.rand(n: j)
				} while base < 2
				let lb = TMInt.log(a, b: base)!
				var bn = TMInt.pow(base, b: lb)!
				
				/* "bn" must be smaller than or equal to "a" at this point. */
				#expect(bn <= a)
				
				bn *= base
				
				/* "bn" must be bigger than "a" at this point. */
				#expect(bn > a)
			}
		}
	}
	
	@Test func incTests() async throws {
		let mask = (1<<TMInt.bitsPerDigit) - 1
		
		/* Does it increment inside the limits of a MP_xBIT limb? */
		var a = TMInt(mask/2)
		a.inc()
		#expect(a == (mask/2+1))
		
		/* Does it increment outside of the limits of a MP_xBIT limb? */
		a = TMInt(mask)
		var b = TMInt(mask)
		a.inc()
		b = b + 1
		#expect(a == b)
		
		/* Does it increment from -1 to 0? */
		a = -1
		a.inc()
		#expect(a == 0)
		
		/* Does it increment from -(MP_MASK + 1) to -MP_MASK? */
		a = TMInt(mask)
		a.inc()
		a.negate()
		a.inc()
		#expect(a.isNeg)
		
		#expect(a.magnitude == mask)
	}
	
	@Test func decTests() async throws {
		let mask = (1<<TMInt.bitsPerDigit) - 1
		
		/* Does it decrement inside the limits of a MP_xBIT limb? */
		var a = TMInt(mask/2)
		a.dec()
		#expect(a == (mask/2-1))
		
		/* Does it decrement outside of the limits of a MP_xBIT limb? */
		a = TMInt(mask)
		a = a + 1
		a.dec()
		#expect(a == mask)
		
		/* Does it decrement from 0 to -1? */
		a = 0
		a.dec()
		#expect(a.isNeg)
		
		/* Does it decrement from -MP_MASK to -(MP_MASK+1)? */
		a = TMInt(mask)
		a.negate()
		var b = TMInt(mask)
		b.negate()
		b = b - 1
		a.dec()
		#expect(a == b)
	}
	
	@Test func rootnTests() async throws {
		let input: [String] = [
			"4n9cbk886QtLQmofprid3l2Q0GD8Yv979Lh8BdZkFE8g2pDUUSMBET/+M/YFyVZ3mBp",
			"5NlgzHhmIX05O5YoW5yW5reAlVNtRAlIcN2dfoATnNdc1Cw5lHZUTwNthmK6/ZLKfY6",
			"3gweiHDX+ji5utraSe46IJX+uuh7iggs63xIpMP5MriU4Np+LpHI5are8RzS9pKh9xP",
			"5QOJUSKMrfe7LkeyJOlupS8h7bjT+TXmZkDzOjZtfj7mdA7cbg0lRX3CuafhjIrpK8S",
			"4HtYFldVkyVbrlg/s7kmaA7j45PvLQm+1bbn6ehgP8tVoBmGbv2yDQI1iQQze4AlHyN",
			"3bwCUx79NAR7c68OPSp5ZabhZ9aBEr7rWNTO2oMY7zhbbbw7p6shSMxqE9K9nrTNucf",
			"4j5RGb78TfuYSzrXn0z6tiAoWiRI81hGY3el9AEa9S+gN4x/AmzotHT2Hvj6lyBpE7q",
			"4lwg30SXqZhEHNsl5LIXdyu7UNt0VTWebP3m7+WUL+hsnFW9xJe7UnzYngZsvWh14IE",
			"1+tcqFeRuGqjRADRoRUJ8gL4UUSFQVrVVoV6JpwVcKsuBq5G0pABn0dLcQQQMViiVRj",
			"hXwxuFySNSFcmbrs/coz4FUAaUYaOEt+l4V5V8vY71KyBvQPxRq/6lsSrG2FHvWDax"
		]
		
		/* roots 3-100 of the above */
		let root: [[String]] = [
			[
				"9163694094944489658600517465135586130944",
				"936597377180979771960755204040", "948947857956884030956907",
				"95727185767390496595", "133844854039712620", "967779611885360",
				"20926191452627", "974139547476", "79203891950", "9784027073",
				"1667309744", "365848129", "98268452", "31109156", "11275351",
				"4574515", "2040800", "986985", "511525", "281431", "163096",
				"98914", "62437", "40832", "27556", "19127", "13614", "9913",
				"7367", "5577", "4294", "3357", "2662", "2138", "1738", "1428",
				"1185", "993", "839", "715", "613", "530", "461", "403", "355",
				"314", "279", "249", "224", "202", "182", "166", "151", "138",
				"126", "116", "107", "99", "92", "85", "79", "74", "69", "65", "61",
				"57", "54", "51", "48", "46", "43", "41", "39", "37", "36", "34",
				"32", "31", "30", "28", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"9534798256755061606359588498764080011382",
				"964902943621813525741417593772", "971822399862464674540423",
				"97646291566833512831", "136141536090599560", "982294733581430",
				"21204945933335", "985810529393", "80066084985", "9881613813",
				"1682654547", "368973625", "99051783", "31341581", "11354620",
				"4604882", "2053633", "992879", "514434", "282959", "163942",
				"99406", "62736", "41020", "27678", "19208", "13670", "9952",
				"7395", "5598", "4310", "3369", "2671", "2145", "1744", "1433",
				"1189", "996", "842", "717", "615", "531", "462", "404", "356",
				"315", "280", "250", "224", "202", "183", "166", "151", "138",
				"127", "116", "107", "99", "92", "85", "80", "74", "70", "65", "61",
				"58", "54", "51", "48", "46", "43", "41", "39", "37", "36", "34",
				"32", "31", "30", "29", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"8398539113202579297642815367509019445624",
				"877309458945432597462853440936", "900579899458998599215071",
				"91643543761699761637", "128935656335800903", "936647990947203",
				"20326748623514", "948988882684", "77342677787", "9573063447",
				"1634096832", "359076114", "96569670", "30604705", "11103188",
				"4508519", "2012897", "974160", "505193", "278105", "161251",
				"97842", "61788", "40423", "27291", "18949", "13492", "9826",
				"7305", "5532", "4260", "3332", "2642", "2123", "1726", "1418",
				"1177", "986", "834", "710", "610", "527", "458", "401", "353",
				"312", "278", "248", "223", "201", "181", "165", "150", "137",
				"126", "116", "107", "99", "91", "85", "79", "74", "69", "65", "61",
				"57", "54", "51", "48", "46", "43", "41", "39", "37", "35", "34",
				"32", "31", "30", "28", "27", "26", "25", "24", "23", "22", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"9559098494021810340217797724866627755195",
				"966746709063325235560830083787", "973307706084821682248292",
				"97770642291138756434", "136290128605981259", "983232784778520",
				"21222944848922", "986563584410", "80121684894", "9887903837",
				"1683643206", "369174929", "99102220", "31356542", "11359721",
				"4606836", "2054458", "993259", "514621", "283057", "163997",
				"99437", "62755", "41032", "27686", "19213", "13674", "9955",
				"7397", "5599", "4311", "3370", "2672", "2146", "1744", "1433",
				"1189", "996", "842", "717", "615", "532", "462", "404", "356",
				"315", "280", "250", "224", "202", "183", "166", "151", "138",
				"127", "116", "107", "99", "92", "86", "80", "74", "70", "65", "61",
				"58", "54", "51", "48", "46", "43", "41", "39", "37", "36", "34",
				"32", "31", "30", "29", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"8839202025813295923132694443541993309220",
				"911611499784863252820288596270", "928640961450376817534853",
				"94017030509441723821", "131792686685970629", "954783483196511",
				"20676214073400", "963660189823", "78428929840", "9696237956",
				"1653495486", "363032624", "97562430", "30899570", "11203842",
				"4547110", "2029216", "981661", "508897", "280051", "162331",
				"98469", "62168", "40663", "27446", "19053", "13563", "9877",
				"7341", "5558", "4280", "3347", "2654", "2132", "1733", "1424",
				"1182", "990", "837", "713", "612", "529", "460", "402", "354",
				"313", "279", "249", "223", "201", "182", "165", "150", "138",
				"126", "116", "107", "99", "92", "85", "79", "74", "69", "65", "61",
				"57", "54", "51", "48", "46", "43", "41", "39", "37", "36", "34",
				"32", "31", "30", "28", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"8338442683973420410660145045849076963795",
				"872596990706967613912664152945", "896707843885562730147307",
				"91315073695274540969", "128539440806486007", "934129001105825",
				"20278149285734", "946946589774", "77191347471", "9555892093",
				"1631391010", "358523975", "96431070", "30563524", "11089126",
				"4503126", "2010616", "973111", "504675", "277833", "161100",
				"97754", "61734", "40390", "27269", "18934", "13482", "9819",
				"7300", "5528", "4257", "3330", "2641", "2122", "1725", "1417",
				"1177", "986", "833", "710", "609", "527", "458", "401", "353",
				"312", "278", "248", "222", "200", "181", "165", "150", "137",
				"126", "116", "107", "99", "91", "85", "79", "74", "69", "65", "61",
				"57", "54", "51", "48", "46", "43", "41", "39", "37", "35", "34",
				"32", "31", "30", "28", "27", "26", "25", "24", "23", "22", "22",
				"21", "20", "20", "19", "18", "18", "17", "17", "16", "16", "15"
			], [
				"9122818552483814953977703257848970704164",
				"933462289569511464780529972314", "946405863353935713909178",
				"95513446972056321834", "133588658082928446",
				"966158521967027", "20895030642048", "972833934108",
				"79107381638", "9773098125", "1665590516", "365497822",
				"98180628", "31083090", "11266459", "4571108", "2039360",
				"986323", "511198", "281260", "163001", "98858",
				"62404", "40811", "27543", "19117", "13608", "9908",
				"7363", "5575", "4292", "3356", "2661", "2138",
				"1737", "1428", "1185", "993", "839", "714", "613",
				"530", "461", "403", "355", "314", "279", "249",
				"224", "202", "182", "165", "151", "138", "126",
				"116", "107", "99", "92", "85", "79", "74", "69",
				"65", "61", "57", "54", "51", "48", "46", "43",
				"41", "39", "37", "36", "34", "32", "31", "30",
				"28", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17",
				"16", "16", "15"
			], [
				"9151329724083804100369546479681933027521",
				"935649419557299174433860420387", "948179413831316112751907",
				"95662582675170358900", "133767426788182384",
				"967289728859610", "20916775466497", "973745045600",
				"79174731802", "9780725058", "1666790321", "365742295",
				"98241919", "31101281", "11272665", "4573486", "2040365",
				"986785", "511426", "281380", "163067", "98897",
				"62427", "40826", "27552", "19124", "13612", "9911",
				"7366", "5576", "4294", "3357", "2662", "2138",
				"1738", "1428", "1185", "993", "839", "715", "613",
				"530", "461", "403", "355", "314", "279", "249",
				"224", "202", "182", "165", "151", "138", "126",
				"116", "107", "99", "92", "85", "79", "74", "69",
				"65", "61", "57", "54", "51", "48", "46", "43",
				"41", "39", "37", "36", "34", "32", "31", "30",
				"28", "27", "26", "25", "24", "23", "23", "22",
				"21", "20", "20", "19", "18", "18", "17", "17",
				"16", "16", "15"
			], [
				"6839396355168045468586008471269923213531",
				"752078770083218822016981965090", "796178899357307807726034",
				"82700643015444840424", "118072966296549115",
				"867224751770392", "18981881485802", "892288574037",
				"73130030771", "9093989389", "1558462688", "343617470",
				"92683740", "29448679", "10708016", "4356820", "1948676",
				"944610", "490587", "270425", "156989", "95362",
				"60284", "39477", "26675", "18536", "13208", "9627",
				"7161", "5426", "4181", "3272", "2596", "2087",
				"1697", "1395", "1159", "971", "821", "700", "601",
				"520", "452", "396", "348", "308", "274", "245",
				"220", "198", "179", "163", "148", "136", "124",
				"114", "106", "98", "91", "84", "78", "73", "68",
				"64", "60", "57", "53", "50", "48", "45", "43",
				"41", "39", "37", "35", "34", "32", "31", "29",
				"28", "27", "26", "25", "24", "23", "22", "22",
				"21", "20", "19", "19", "18", "18", "17", "17",
				"16", "16", "15"
			], [
				"4788090721380022347683138981782307670424",
				"575601315594614059890185238256", "642831903229558719812840",
				"69196031110028430211", "101340693763170691",
				"758683936560287", "16854690815260", "801767985909",
				"66353290503", "8318415180", "1435359033", "318340531",
				"86304307", "27544217", "10054988", "4105446", "1841996",
				"895414", "466223", "257591", "149855", "91205",
				"57758", "37886", "25639", "17842", "12730", "9290",
				"6918", "5248", "4048", "3170", "2518", "2026",
				"1649", "1357", "1128", "946", "800", "682", "586",
				"507", "441", "387", "341", "302", "268", "240",
				"215", "194", "176", "160", "146", "133", "122",
				"112", "104", "96", "89", "83", "77", "72", "67",
				"63", "59", "56", "53", "50", "47", "45", "42",
				"40", "38", "36", "35", "33", "32", "30", "29",
				"28", "27", "26", "25", "24", "23", "22", "21",
				"21", "20", "19", "19", "18", "17", "17", "16",
				"16", "15", "15"
			]
		]
		
		for i in 0..<10 {
			let a = TMInt(input[i], radix: 64)
			for j in 3..<100 {
				let c = TMInt.root(a, n: j)
				let r = TMInt(root[i][j-3], radix: 10)
				#expect(r == c)
			}
		}
		
		/* 0^(1/x) = 0 with x != 0 is allowed, test */
		var a = TMInt.zero
		var c = TMInt.root(a, n: 2)
		#expect(c == 0)
		
		/* Not allowed: division by zero */
		#expect(TMInt.root(2, n: 0) == nil)
		
		/* root^base == input with small input and base */
		#expect(TMInt.root(4, n: 2) == 2)
		
		/* (root^base)^(1/(base + 1)) with small root */
		a = 2
		a = TMInt.pow(a, b: 48)!
		c = TMInt.root(a, n: 49)
		#expect(c == 1)
	}
	
	@Test func radixSizeTests() async throws {
		let results = [
			0, 0, 1627, 1027, 814, 702, 630, 581, 543,
			514, 491, 471, 455, 441, 428, 418, 408, 399,
			391, 384, 378, 372, 366, 361, 356, 352, 347,
			343, 340, 336, 333, 330, 327, 324, 321, 318,
			316, 314, 311, 309, 307, 305, 303, 301, 299,
			298, 296, 294, 293, 291, 290, 288, 287, 285,
			284, 283, 281, 280, 279, 278, 277, 276, 275,
			273, 272
		]
		
		/* number to result in a different size for every base: 67^(4 * 67) */
		var a = TMInt(67)
		a = TMInt.pow(a, b: 268)!
		
		for radix in 2..<65 {
			var size = TMInt.radixSize(a: a, radix: radix)
			#expect(size == results[radix])
			
			size = TMInt.radixSize(a: -a, radix: radix)
			#expect(size == results[radix] + 1)
		}
	}
	
}

