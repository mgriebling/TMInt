import Testing
@testable import TMInt

@Test func example() async throws {
	let n1 = 12_345_678
	let n2 = 10_000
	let n2root = 100
	
    let tenK = String(n2)
	let a = TMInt(tenK)
	let d = TMInt(n1)

	print("d = \(d), words = \(d.words)")
	let b = TMInt.sqrt(a)
	let c = a + d
	print("\(a) + \(d) = \(c)")
	#expect(c == (n1 + n2))
	
	let s = String(b)
	let s2 = String(a)
	#expect(s2 == tenK)
	#expect(s == String(n2root))
	print("sqrt(\(s2)) = \(s)")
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
	var d = TMInt.pow(a, y: b, mod: c)
	#expect(d == 0)
	
	c = 7
	#expect(TMInt.pow(a, y: b, mod: c) == nil)
	
	/* Check if exptmod(n, 0, 1) == 1 */
	b = 0
	d = TMInt.pow(a, y: b, mod: c)
	#expect(d == 1)

	#expect(a.isEven != a.isOdd)
}
