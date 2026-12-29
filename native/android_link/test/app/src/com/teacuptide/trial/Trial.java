package com.teacuptide.trial;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;
import com.teacuptide.link.AndroidLink;
import com.teacuptide.link.Lock;
import java.io.File;
import java.io.FileOutputStream;
import org.godotengine.godot.Godot;

/** Stands in for the game: asks what it is told to ask (am start --es what --es with), and writes what happens to the log. */
public class Trial extends Activity {
	private AndroidLink link;

	@Override
	protected void onCreate(Bundle state) {
		super.onCreate(state);
		link = new AndroidLink(Godot.getInstance(this)) {
			@Override
			protected Activity getActivity() {
				return Trial.this;
			}

			@Override
			protected Context getContext() {
				return Trial.this;
			}
		};
		link.onMainCreate(this);
		try {
			for (String name : new String[] {"card.png", "Teacup Tide home.json"}) {
				File file = new File(getFilesDir(), name);
				if (file.exists()) continue;
				FileOutputStream out = new FileOutputStream(file);
				out.write("{\"home\": \"Zoë's crab\"}".getBytes("UTF-8"));
				out.close();
			}
		} catch (java.io.IOException e) {
			Log.i("LINK", "no files: " + e);
		}
		Thread game = new Thread(() -> {
			while (!isDestroyed()) {
				String next = link.take();
				if (next.isEmpty()) android.os.SystemClock.sleep(30);
				else Log.i("LINK", next);
			}
		});
		game.setDaemon(true);
		game.start();
		onNewIntent(getIntent());
	}

	@Override
	protected void onNewIntent(Intent intent) {
		super.onNewIntent(intent);
		String what = intent.getStringExtra("what");
		if (what == null) return;
		if (what.equals("many")) {
			new Thread(this::many).start();
			return;
		}
		String with = intent.getStringExtra("with");
		with = with == null ? "{}" : new String(android.util.Base64.decode(with, android.util.Base64.DEFAULT));
		Log.i("LINK", "{\"e\":\"asked\",\"what\":\"" + what + "\",\"can\":" + link.ask(what, with.replace("HERE", getFilesDir().getPath())) + "}");
	}

	/** A lock that fails once in some hundreds wouldn't show in a few tries. */
	private void many() {
		int wrong = 0, tried = 0;
		for (; tried < 2000; tried++) {
			String[] pair = Lock.newLock();
			String text = "K7QF2MWT" + tried;
			String locked = pair == null ? null : Lock.lock(pair[1], text);
			if (locked == null || !text.equals(Lock.unlock(pair[0], locked))) {
				wrong++;
				Log.i("LINK", "{\"e\":\"wrong\",\"open\":\"" + (pair == null ? "" : pair[0]) + "\",\"locked\":\"" + locked + "\"}");
			}
		}
		Log.i("LINK", "{\"e\":\"many\",\"tried\":" + tried + ",\"wrong\":" + wrong + "}");
	}

	@Override
	protected void onStart() {
		super.onStart();
		link.onMainStart();
	}

	@Override
	protected void onActivityResult(int request, int result, Intent data) {
		super.onActivityResult(request, result, data);
		link.onMainActivityResult(request, result, data);
	}
}
