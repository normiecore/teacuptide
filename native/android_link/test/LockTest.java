import com.teacuptide.link.Lock;
import java.io.BufferedReader;
import java.io.FileInputStream;
import java.io.InputStreamReader;
import java.lang.reflect.Method;
import java.util.Arrays;
import java.util.Random;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * The locks by themselves, on a computer or inside Android: java LockTest FILE, where FILE is made_by_apple.txt.
 * Whether an iPhone opens them is asked by scripts/check_locks.py.
 */
public class LockTest {
	static int failed = 0;

	static void check(boolean good, String what) {
		System.out.println((good ? "ok      " : "FAILED  ") + what);
		if (!good) failed++;
	}

	static byte[] gcm(byte[] both, byte[] in, boolean lock) throws Exception {
		Method m = Lock.class.getDeclaredMethod("gcm", byte[].class, byte[].class, int.class, int.class, boolean.class);
		m.setAccessible(true);
		return (byte[]) m.invoke(null, both, in, 0, in.length, lock);
	}

	public static void main(String[] args) throws Exception {
		String key = "K7QF2MWTXK7QF2MWTXK7QF2M";
		String[] ann = Lock.newLock(), ben = Lock.newLock();
		check(ann != null && ben != null && !ann[1].equals(ben[1]), "two pairs");
		check(ann[1].length() == 88 && ann[0].length() == 132, "the halves are as long as an iPhone's");
		String locked = Lock.lock(ben[1], key);
		check(!locked.equals(Lock.lock(ben[1], key)), "the same words never look the same twice");
		check(key.equals(Lock.unlock(ben[0], locked)), "Ben opens it");
		check(Lock.unlock(ann[0], locked) == null, "Ann can't");
		check(Lock.unlock(ben[1], locked) == null, "nor can anybody with the half that is given out");
		for (String bad : new String[] {null, "", "x", "????", "AAAA", "AA=A", key, locked}) {
			check(Lock.lock(bad, key) == null && Lock.unlock(bad, locked) == null && (locked.equals(bad) || Lock.unlock(ben[0], bad) == null), "nothing comes of " + bad);
		}
		int wrong = 0;
		for (int i = 0; i < locked.length() - 4; i++) {
			String other = locked.substring(0, i) + (locked.charAt(i) == 'A' ? 'B' : 'A') + locked.substring(i + 1);
			if (Lock.unlock(ben[0], other) != null) wrong++;
		}
		check(wrong == 0, "one letter changed anywhere and it stays shut");
		char[] zeros = new char[88];
		Arrays.fill(zeros, 'A');
		check(Lock.lock("BA" + new String(zeros, 0, 85) + "=", key) == null, "a point that isn't on the curve is refused");

		wrong = 0;
		for (int i = 0; i < 600; i++) {  // One number in 256 begins with a zero, which Java leaves out.
			String[] pair = Lock.newLock();
			if (!key.equals(Lock.unlock(pair[0], Lock.lock(pair[1], key)))) wrong++;
		}
		check(wrong == 0, "600 pairs all work");

		boolean takes16 = true;
		Random chance = new Random(7);
		wrong = 0;
		for (int size = 0; size < 200 && takes16; size++) {
			byte[] both = new byte[32], in = new byte[size];
			chance.nextBytes(both);
			chance.nextBytes(in);
			Cipher theirs = Cipher.getInstance("AES/GCM/NoPadding");
			try {
				theirs.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(both, 0, 16, "AES"), new GCMParameterSpec(128, both, 16, 16));
			} catch (java.security.InvalidAlgorithmParameterException e) {
				takes16 = false;
				System.out.println("note    this system's own GCM says: " + e.getMessage());
				break;
			}
			byte[] out = gcm(both, in, true);
			if (!Arrays.equals(theirs.doFinal(in), out) || !Arrays.equals(in, gcm(both, out, false))) wrong++;
		}
		check(wrong == 0, takes16 ? "our GCM agrees with this system's own, 200 lengths" : "nothing here to compare our GCM with");

		int lines = 0;
		wrong = 0;
		if (args.length > 0) {
			BufferedReader in = new BufferedReader(new InputStreamReader(new FileInputStream(args[0]), "UTF-8"));
			for (String line; (line = in.readLine()) != null; ) {
				if (line.startsWith("#") || line.isEmpty()) continue;
				String[] w = line.split(" ", 3);  // The key, what Apple locked, and what it says.
				lines++;
				if (!w[2].equals(Lock.unlock(w[0], w[1]))) wrong++;
			}
			in.close();
			check(lines > 0 && wrong == 0, lines + " made by Apple all open");
		}
		System.out.println(failed == 0 ? "All good" : failed + " FAILED");
		System.exit(failed == 0 ? 0 : 1);
	}
}
