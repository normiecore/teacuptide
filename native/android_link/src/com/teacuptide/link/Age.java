package com.teacuptide.link;

import android.app.Activity;
import com.google.android.play.agesignals.AgeSignalsAccessRequest;
import com.google.android.play.agesignals.AgeSignalsException;
import com.google.android.play.agesignals.AgeSignalsManager;
import com.google.android.play.agesignals.AgeSignalsManagerFactory;
import com.google.android.play.agesignals.AgeSignalsRequest;
import com.google.android.play.agesignals.ApplicableAgeFeaturesRequest;
import com.google.android.play.agesignals.model.AgeSignalsErrorCode;
import com.google.android.play.agesignals.model.AgeSignalsStatus;
import com.google.android.play.agesignals.model.ApplicableAgeFeature;

/**
 * Whether the player is 16 or over, by the age group of their Google account. The answers are those of game/friends/sixteen.gd,
 * and the age group itself goes no further than this file. Google only says it to a game that came from Google Play.
 */
final class Age {
	private static final int GATE = 16;

	private Age() {}

	/** On the main thread. `quiet` asks only where a law has every app ask, and shows nothing. */
	static void ask(Activity activity, boolean quiet) {
		if (activity == null) {
			say("none", quiet);
			return;
		}
		try {
			AgeSignalsManager google = AgeSignalsManagerFactory.create(activity.getApplicationContext());
			if (!quiet) {
				access(google, activity, false);
				return;
			}
			google.getApplicableAgeFeatures(ApplicableAgeFeaturesRequest.builder().build()).addOnSuccessListener(found -> {
				if (found.features().contains(ApplicableAgeFeature.MANDATORY_SHARING)) access(google, activity, true);
				else say("skip", true);
			}).addOnFailureListener(e -> say("none", true));
		} catch (RuntimeException e) {
			say("none", quiet);
		}
	}

	private static void access(AgeSignalsManager google, Activity activity, boolean quiet) {
		google.requestAgeSignalsAccess(AgeSignalsAccessRequest.builder().setActivity(activity).build()).addOnSuccessListener(got -> {
			Integer status = got.ageSignalsStatus();
			if (status == null) say("none", quiet);
			else if (status == AgeSignalsStatus.SHARED) read(google, quiet);
			else if (status == AgeSignalsStatus.VERIFICATION_REQUIRED) say("verify", quiet);
			else say(status == AgeSignalsStatus.NOT_SHARED ? "unshared" : "none", quiet);
		}).addOnFailureListener(e -> say(why(e), quiet));
	}

	private static void read(AgeSignalsManager google, boolean quiet) {
		google.checkAgeSignals(AgeSignalsRequest.builder().build())
			.addOnSuccessListener(age -> say(says(age.ageLower(), age.ageUpper()), quiet))
			.addOnFailureListener(e -> say(why(e), quiet));
	}

	/** An age group that begins before 16 and ends after it says neither. */
	static String says(Integer from, Integer to) {
		if (from != null && from >= GATE) return "yes";
		if (to != null && to < GATE) return "no";
		return from == null && to == null ? "none" : "unclear";
	}

	private static String why(Exception e) {
		if (!(e instanceof AgeSignalsException)) return "none";
		switch (((AgeSignalsException) e).getErrorCode()) {
			case AgeSignalsErrorCode.APP_NOT_OWNED:
				return "store";
			case AgeSignalsErrorCode.API_NOT_AVAILABLE:
			case AgeSignalsErrorCode.PLAY_STORE_NOT_FOUND:
			case AgeSignalsErrorCode.PLAY_STORE_VERSION_OUTDATED:
			case AgeSignalsErrorCode.PLAY_SERVICES_NOT_FOUND:
			case AgeSignalsErrorCode.PLAY_SERVICES_VERSION_OUTDATED:
			case AgeSignalsErrorCode.DEVICE_NOT_SUPPORTED:
				return "old";
			default:
				return "none";
		}
	}

	private static void say(String says, boolean quiet) {
		AndroidLink.tell("age", "says", says, "quiet", quiet);
	}
}
