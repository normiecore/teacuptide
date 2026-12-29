package com.teacuptide.link;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

/**
 * A link such as teacuptide://visit/CODE lands here, whether or not the game is running. It is written down for the game,
 * the game comes to the front, and this page is gone before anybody sees it.
 */
public class LinkOpened extends Activity {
	@Override
	protected void onCreate(Bundle state) {
		super.onCreate(state);
		String url = getIntent().getDataString();
		if (state == null && url != null && url.length() < 200) AndroidLink.tell("opened", "url", url);
		Intent game = getPackageManager().getLaunchIntentForPackage(getPackageName());
		if (game != null) startActivity(game);
		finish();
	}
}
