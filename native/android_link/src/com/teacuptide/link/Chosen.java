package com.teacuptide.link;

import android.content.BroadcastReceiver;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;

/** Hears from Android which app was picked in the share sheet. */
public class Chosen extends BroadcastReceiver {
	@Override
	public void onReceive(Context context, Intent intent) {
		ComponentName to = intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT);
		AndroidLink.shared(intent.getIntExtra("share", 0), true, to == null ? "" : to.getPackageName());
	}
}
