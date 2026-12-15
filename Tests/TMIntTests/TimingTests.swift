//
//  TimingTests.swift
//  TMInt
//
//  Created by Michael Griebling on 13.12.2026.
//

import Testing
@testable import TMInt

struct Timing {

    @Test func averageBenchmark() {
		let clock = ContinuousClock()
		let iterations = 100
		
		// Optional warmup run
		let a = TMInt(1234567890123456789012345678901234567890123456789012345)
		let _ = TMInt.sqrt(a)
		
		let totalDuration = clock.measure {
			for _ in 0..<iterations {
				let _ = TMInt.sqrt(a)
			}
		}
		
		let average = (totalDuration / iterations).formatted(
			.units(allowed: [.microseconds],
				   width: .abbreviated,
				   fractionalPart: .show(length: 1))
		)
		let total = totalDuration.formatted(
			.units(allowed: [.milliseconds],
				   width: .abbreviated,
				   fractionalPart: .show(length: 3))
		)
		print("Total: \(total) | Average per run: \(average)")
    }

}
