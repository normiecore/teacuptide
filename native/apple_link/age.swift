// Whether the player is 16 or over, by the age group of their Apple Account. In Swift because Apple offers it in nothing else.
// Called from apple.m. `say` is given yes, no, unshared, unclear, old, none or skip: see game/friends/sixteen.gd. The age group itself
// goes no further than this file.
import Foundation
import UIKit
import DeclaredAgeRange

private let gate = 16

@available(iOS 26.0, *)
@MainActor private func ask(_ quiet: Bool, _ page: UIViewController) async -> String {
	do {
		if quiet {  // Only where a law has every app ask.
			if #available(iOS 26.4, *) {
				guard try await AgeRangeService.shared.requiredRegulatoryFeatures.contains(.declaredAgeRangeRequired) else { return "skip" }
			} else if #available(iOS 26.2, *) {
				guard try await AgeRangeService.shared.isEligibleForAgeFeatures else { return "skip" }
			} else {
				return "skip"
			}
		}
		switch try await AgeRangeService.shared.requestAgeRange(ageGates: gate, in: page) {
		case .sharing(let range):
			if let from = range.lowerBound, from >= gate { return "yes" }
			if let to = range.upperBound, to <= gate { return "no" }
			return "unclear"  // A region can have ages of its own. One that begins before 16 and ends after it says neither.
		case .declinedSharing:
			return "unshared"
		@unknown default:
			return "none"
		}
	} catch {
		return "none"
	}
}

@_cdecl("link_age")
public func linkAge(_ quiet: Bool, _ page: UnsafeMutableRawPointer, _ say: @escaping @convention(c) (UnsafePointer<CChar>, Bool) -> Void) {
	let page = Unmanaged<UIViewController>.fromOpaque(page).takeUnretainedValue()
	guard #available(iOS 26.0, *) else {
		(quiet ? "skip" : "old").withCString { say($0, quiet) }
		return
	}
	Task { @MainActor in
		let says = await ask(quiet, page)
		says.withCString { say($0, quiet) }
	}
}
