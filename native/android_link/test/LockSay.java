import com.teacuptide.link.Lock;
import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.util.Base64;

/** Answers scripts/check_locks.py, one line for each line. native/apple_link/lock_say.m says the same for Apple. */
public class LockSay {
	public static void main(String[] args) throws Exception {
		BufferedReader in = new BufferedReader(new InputStreamReader(System.in, "UTF-8"));
		for (String line; (line = in.readLine()) != null; ) {
			String[] w = line.split(" ", -1);
			String out = null;
			if (w[0].equals("new")) {
				String[] pair = Lock.newLock();
				out = pair == null ? null : pair[0] + " " + pair[1];
			} else if (w[0].equals("lock")) {
				out = Lock.lock(w[1], new String(Base64.getDecoder().decode(w[2]), "UTF-8"));
			} else if (w[0].equals("unlock")) {
				String text = Lock.unlock(w[1], w[2]);
				out = text == null ? null : "=" + Base64.getEncoder().encodeToString(text.getBytes("UTF-8"));
			}
			System.out.println(out == null ? "no" : out);
			System.out.flush();
		}
	}
}
