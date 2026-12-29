package com.teacuptide.trial;

import android.app.Activity;
import android.net.Uri;
import android.os.Bundle;
import android.util.Log;
import java.io.InputStream;

/** An app to share a picture with. */
public class Caught extends Activity {
	@Override
	protected void onCreate(Bundle state) {
		super.onCreate(state);
		Uri uri = getIntent().getParcelableExtra(android.content.Intent.EXTRA_STREAM);
		try (InputStream in = getContentResolver().openInputStream(uri)) {
			Log.i("LINK", "{\"e\":\"caught\",\"type\":\"" + getContentResolver().getType(uri) + "\",\"size\":" + in.read(new byte[1000]) + "}");
		} catch (Exception e) {
			Log.i("LINK", "{\"e\":\"caught\",\"size\":0}");
		}
		finish();
	}
}
