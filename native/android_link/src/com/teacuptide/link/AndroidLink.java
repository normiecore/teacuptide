package com.teacuptide.link;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.PendingIntent;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.net.Uri;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.VibrationAttributes;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.provider.Settings;
import androidx.core.content.FileProvider;
import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * The Android side of what game/friends/apple.gd asks a phone for, in the words of native/apple_link/apple.m.
 * Everything asked for returns at once. What comes of it is queued and collected by take(), on Godot's own thread.
 *
 * asks:    new_lock {id} | lock {id, shut, text} | unlock {id, open, text}, see Lock.java
 *          share {text, image} | open_file {} | touch {hard 0 to 1} | phone {}
 *          keep {key, text} | kept {key} | all_kept {starts} | forget {key} | age {quiet}, see Age.java
 *          hand_back {when}, memory the game no longer uses
 * happens: crafted {id, ok, open, shut, text} | shared {done, to} | share_failed | file {text, found, chosen}
 *          phone {...} | keeping {key, ok} | kept {key, text, found, ok} | all_kept {all, ok}
 *          age {says, quiet}, see game/friends/sixteen.gd
 *          handed_back {when, from, to}, in MB
 *          opened {url}, when the game was opened by a link such as teacuptide://visit/CODE. It comes without being asked for
 * Made for Android 10 (SDK 29) and later, which Godot asks for when it draws with Vulkan.
 * Anything else, such as playing together or notifications, answers false: this phone can't do it by itself.
 */
public class AndroidLink extends GodotPlugin {
	private static final int SHARE = 0x7ea1, SAVE = 0x7ea2, OPEN = 0x7ea3;  // Told apart from Godot's own pages by these.
	private static final int MOST = 4000000;  // Bytes in a file that is opened. A home is under 100 KB. Someone may pick a film.
	private static final long CHOSEN_WITHIN = 2500;  // Android closes the share sheet first, and may say only a second later what was chosen.

	private static final ConcurrentLinkedQueue<String> happened = new ConcurrentLinkedQueue<>();
	private static final Handler front = new Handler(Looper.getMainLooper());
	private static int shares = 0;  // Counts them, so that a late answer to one isn't taken for the next. Only on the main thread.
	private static boolean answered = true, picked = false;

	private final ExecutorService work = Executors.newSingleThreadExecutor();  // One at a time, so that a copy kept twice ends as the last.
	private File saving;
	private volatile boolean otherSound = false;
	private static final boolean canPurge = loaded();

	private static native boolean purge();  // c/hand_back.c

	private static boolean loaded() {
		try {
			System.loadLibrary("handback");
			return true;
		} catch (UnsatisfiedLinkError e) {  // The little app that tries this code is made without it.
			return false;
		}
	}

	public AndroidLink(Godot godot) {
		super(godot);
	}

	@Override
	public String getPluginName() {
		return "AndroidLink";
	}

	@UsedByGodot
	public String take() {
		String next = happened.poll();
		return next == null ? "" : next;
	}

	@UsedByGodot
	public boolean ask(String what, String with) {
		JSONObject more;
		try {
			more = new JSONObject(with);
		} catch (JSONException e) {
			return false;
		}
		switch (what) {
			case "new_lock":
			case "lock":
			case "unlock":
				work.execute(() -> craft(what, more));
				return true;
			case "keep":
			case "kept":
			case "all_kept":
			case "forget":
				work.execute(() -> keeping(what, more));
				return true;
			case "phone":
				work.execute(this::phone);
				return true;
			case "hand_back":
				if (!canPurge) return false;
				work.execute(() -> {
					double from = used();
					if (purge()) tell("handed_back", "when", more.optString("when"), "from", from, "to", used());
				});
				return true;
			case "touch":
				work.execute(() -> touch(more.optDouble("hard", 0.3)));
				return true;
			case "share":
				front.post(() -> share(more.optString("text"), more.optString("image")));
				return true;
			case "age":
				front.post(() -> Age.ask(getActivity(), more.optBoolean("quiet")));
				return true;
			case "open_file":
				front.post(this::openFile);
				return true;
			default:
				return false;
		}
	}

	/** Names and values by turns. */
	static void tell(String what, Object... more) {
		try {
			JSONObject all = new JSONObject().put("e", what);
			for (int i = 0; i < more.length; i += 2) all.put((String) more[i], more[i + 1]);
			happened.add(all.toString());
		} catch (JSONException e) {
			happened.add("{\"e\":\"failed\"}");
		}
	}

	private static void craft(String what, JSONObject with) {
		String id = with.optString("id"), text = with.optString("text");
		if (what.equals("new_lock")) {
			String[] pair = Lock.newLock();
			if (pair != null) {
				tell("crafted", "id", id, "ok", true, "open", pair[0], "shut", pair[1]);
				return;
			}
		} else if (with.opt("text") instanceof String) {
			String out = what.equals("lock") ? Lock.lock(with.optString("shut"), text) : Lock.unlock(with.optString("open"), text);
			if (out != null) {
				tell("crafted", "id", id, "ok", true, "text", out);
				return;
			}
		}
		tell("crafted", "id", id, "ok", false);
	}

	// --- Copies of homes -----------------------------------------------------------------------------------------------
	// They lie in a file of their own, and Android's backup takes that file and no other (res/xml/kept_only.xml). So a home
	// goes to the player's Google account only if they have turned copies on, which is when the game first keeps one.

	private void keeping(String what, JSONObject with) {
		Context context = getContext();
		if (context == null) return;
		SharedPreferences kept = context.getSharedPreferences("kept", Context.MODE_PRIVATE);
		String key = with.optString("key");
		switch (what) {
			case "keep":
				if (key.isEmpty() || !(with.opt("text") instanceof String)) return;
				tell("keeping", "key", key, "ok", kept.edit().putString(key, with.optString("text")).commit());
				break;
			case "kept":
				String text = kept.getString(key, null);
				tell("kept", "key", key, "found", text != null, "text", text == null ? "" : text, "ok", true);
				break;
			case "all_kept":
				JSONObject all = new JSONObject();
				try {
					for (Map.Entry<String, ?> one : kept.getAll().entrySet()) {
						if (one.getKey().startsWith(with.optString("starts")) && one.getValue() instanceof String) all.put(one.getKey(), one.getValue());
					}
				} catch (JSONException e) {
					return;
				}
				tell("all_kept", "all", all, "ok", true);
				break;
			case "forget":
				kept.edit().remove(key).commit();
				break;
		}
	}

	// --- Handing something to another app, and files ---------------------------------------------------------------------

	private void share(String text, String path) {
		Activity activity = getActivity();
		File file = path.isEmpty() ? null : new File(path);
		if (activity == null || (file == null ? text.isEmpty() : !file.canRead())) {
			tell("share_failed");
			return;
		}
		try {
			if (file != null && file.getName().endsWith(".json")) {  // A home, which the player wants to have as a file.
				saving = file;
				shares++;  // Nothing late about the one before is told from here on.
				picked = true;
				activity.startActivityForResult(new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
						.setType("application/json").putExtra(Intent.EXTRA_TITLE, file.getName()), SAVE);
				return;
			}
			Intent send = new Intent(Intent.ACTION_SEND);
			if (!text.isEmpty()) send.putExtra(Intent.EXTRA_TEXT, text);
			if (file == null) {
				send.setType("text/plain");
			} else {
				Uri uri = FileProvider.getUriForFile(activity, activity.getPackageName() + ".fileprovider", file);
				send.setType(file.getName().endsWith(".png") ? "image/png" : file.getName().endsWith(".mov") ? "video/quicktime" : "image/jpeg").putExtra(Intent.EXTRA_STREAM, uri);
				send.setClipData(ClipData.newRawUri(null, uri));  // Without it the sheet can't show the picture.
				send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
			}
			int changeable = Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0;  // Android writes in it what was chosen.
			PendingIntent chosen = PendingIntent.getBroadcast(activity, SHARE, new Intent(activity, Chosen.class).putExtra("share", ++shares).addFlags(Intent.FLAG_RECEIVER_FOREGROUND), PendingIntent.FLAG_UPDATE_CURRENT | changeable);
			answered = picked = false;
			activity.startActivityForResult(Intent.createChooser(send, null, chosen.getIntentSender()), SHARE);
		} catch (RuntimeException e) {  // No app for it, or a file that may not be handed out.
			answered = true;
			tell("share_failed", "why", String.valueOf(e.getMessage()));
		}
	}

	/** An app was picked in the share sheet, `to`, or it was closed with nothing picked. Said once, unless word of a pick comes
	 *  after all. */
	static void shared(int share, boolean done, String to) {
		if (share != shares || picked || answered && !done) return;
		answered = true;
		picked = done;
		tell("shared", "done", done, "to", to);
	}

	/** The player picks one file. Only that one is read, and never changed. */
	private void openFile() {
		Activity activity = getActivity();
		try {
			activity.startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), OPEN);
		} catch (RuntimeException e) {
			tell("file", "chosen", false, "found", false, "text", "");
		}
	}

	@Override
	public void onMainActivityResult(int request, int result, Intent data) {
		Uri uri = result == Activity.RESULT_OK && data != null ? data.getData() : null;
		if (request == SHARE) {
			int share = shares;
			front.postDelayed(() -> shared(share, false, ""), CHOSEN_WITHIN);
		} else if (request == SAVE) {
			File from = saving;
			if (uri == null || from == null) tell("shared", "done", false, "to", "");
			else work.execute(() -> save(from, uri));
		} else if (request == OPEN) {
			if (uri == null) tell("file", "chosen", false, "found", false, "text", "");
			else work.execute(() -> read(uri));
		}
	}

	private void save(File from, Uri to) {
		try (InputStream in = new FileInputStream(from); OutputStream out = getContext().getContentResolver().openOutputStream(to, "wt")) {
			copy(in, out, Long.MAX_VALUE);
			out.flush();
		} catch (IOException | RuntimeException e) {
			tell("share_failed", "why", String.valueOf(e.getMessage()));
			return;
		}
		tell("shared", "done", true, "to", "file");
	}

	private void read(Uri from) {
		String text = null;
		try (InputStream in = getContext().getContentResolver().openInputStream(from)) {
			ByteArrayOutputStream all = new ByteArrayOutputStream();
			if (copy(in, all, MOST)) text = StandardCharsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(all.toByteArray())).toString();
		} catch (IOException | RuntimeException e) {
			text = null;  // It isn't text, or it can't be read.
		}
		tell("file", "chosen", true, "found", text != null, "text", text == null ? "" : text);
	}

	/** False if there was more than `most`. */
	private static boolean copy(InputStream in, OutputStream out, long most) throws IOException {
		if (in == null || out == null) throw new IOException("closed");
		byte[] some = new byte[16384];
		long all = 0;
		for (int n; (n = in.read(some)) > 0; ) {
			all += n;
			if (all > most) return false;
			out.write(some, 0, n);
		}
		return true;
	}

	// --- A tap in the hand -------------------------------------------------------------------------------------------------
	// Said to be a touch, so that it keeps quiet when touch feedback is off in the phone's settings.

	private void touch(double hard) {
		Context context = getContext();
		Vibrator hand = context == null ? null : (Vibrator) context.getSystemService(Context.VIBRATOR_SERVICE);
		if (hand == null || !hand.hasVibrator()) return;
		hard = Math.max(0.0, Math.min(1.0, hard));
		VibrationEffect effect;
		if (Build.VERSION.SDK_INT >= 30 && hand.areAllPrimitivesSupported(VibrationEffect.Composition.PRIMITIVE_TICK, VibrationEffect.Composition.PRIMITIVE_CLICK)) {
			int kind = hard < 0.35 ? VibrationEffect.Composition.PRIMITIVE_TICK : VibrationEffect.Composition.PRIMITIVE_CLICK;
			effect = VibrationEffect.startComposition().addPrimitive(kind, (float) (0.4 + 0.6 * hard)).compose();
		} else {
			effect = VibrationEffect.createPredefined(hard < 0.35 ? VibrationEffect.EFFECT_TICK : hard < 0.65 ? VibrationEffect.EFFECT_CLICK : VibrationEffect.EFFECT_HEAVY_CLICK);
		}
		if (Build.VERSION.SDK_INT >= 33) hand.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH));
		else hand.vibrate(effect, new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).build());
	}

	// --- What the phone says about itself ------------------------------------------------------------------------------------

	@Override
	public android.view.View onMainCreate(Activity activity) {
		listen(activity);
		return null;
	}

	@Override
	public void onMainStart() {
		listen(getActivity());
	}

	/** Android can't tell the game's own music from anybody else's, so it is asked while the game is still silent. */
	private void listen(Activity activity) {
		AudioManager sound = activity == null ? null : (AudioManager) activity.getSystemService(Context.AUDIO_SERVICE);
		if (sound != null) otherSound = sound.isMusicActive();
	}

	private void phone() {
		Context context = getContext();
		if (context == null) return;
		PowerManager power = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
		BatteryManager battery = (BatteryManager) context.getSystemService(Context.BATTERY_SERVICE);
		ActivityManager.MemoryInfo memory = new ActivityManager.MemoryInfo();
		((ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE)).getMemoryInfo(memory);
		int percent = battery.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY);
		float letters = context.getResources().getConfiguration().fontScale;
		float moves = Settings.Global.getFloat(context.getContentResolver(), Settings.Global.ANIMATOR_DURATION_SCALE, 1f);
		String model = Build.MODEL.toLowerCase().startsWith(Build.MANUFACTURER.toLowerCase()) ? Build.MODEL : Build.MANUFACTURER + " " + Build.MODEL;
		tell("phone", "heat", heat(power), "saving", power.isPowerSaveMode(),
			"battery", percent >= 0 && percent <= 100 ? percent / 100.0 : -1.0, "charging", battery.isCharging(),
			"model", model, "system", Build.VERSION.RELEASE, "other_sound", otherSound,
			"less_motion", moves == 0f, "text", letters >= 1.3f ? 1.45 : letters >= 1.15f ? 1.22 : 1.0,
			"used", used(), "room", Math.max(0.0, (memory.availMem - memory.threshold) / 1048576.0));
	}

	/** Android's six steps as Apple's four: 2 is where a phone begins to slow itself down, 3 where it soon has to stop. */
	private static int heat(PowerManager power) {
		int now = power.getCurrentThermalStatus();
		return now >= PowerManager.THERMAL_STATUS_CRITICAL ? 3 : now >= PowerManager.THERMAL_STATUS_SEVERE ? 2 : now > PowerManager.THERMAL_STATUS_NONE ? 1 : 0;
	}

	/** In MB. Android's own count takes far longer than this one. */
	private static double used() {
		double kb = 0;
		try (BufferedReader in = new BufferedReader(new FileReader("/proc/self/status"))) {
			for (String line; (line = in.readLine()) != null; ) {
				if (line.startsWith("VmRSS:") || line.startsWith("VmSwap:")) kb += Double.parseDouble(line.replaceAll("[^0-9]", ""));
			}
		} catch (IOException | NumberFormatException e) {
			return 0;
		}
		return kb / 1024.0;
	}
}
