package com.teacuptide.link;

import java.math.BigInteger;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.Charset;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.MessageDigest;
import java.security.interfaces.ECPrivateKey;
import java.security.interfaces.ECPublicKey;
import java.security.spec.ECFieldFp;
import java.security.spec.ECGenParameterSpec;
import java.security.spec.ECParameterSpec;
import java.security.spec.ECPoint;
import java.security.spec.ECPrivateKeySpec;
import java.security.spec.ECPublicKeySpec;
import java.util.Arrays;
import javax.crypto.Cipher;
import javax.crypto.KeyAgreement;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

/**
 * Locks a short text so that one person can read it, exactly as native/apple_link/lock.m does on an iPhone: what either
 * phone locks, the other opens. Apple calls it kSecKeyAlgorithmECIESEncryptionCofactorVariableIVX963SHA256AESGCM.
 *
 * Nothing here is Android's own, so the same file is tried on a Mac against Apple's code (scripts/check-locks.sh).
 *
 * Android does the curve, SHA-256 and AES. Apple's way starts AES from 16 bytes (the IV) where nearly everybody uses 12, and
 * some GCMs take only 12. Those in Android 7 to 16 take both, which the Locks workflow looks at in each.
 *
 * Every answer is null if it can't be done.
 */
public final class Lock {
	private static final int POINT = 65;  // 4, then 32 bytes across and 32 up.
	private static final int NUMBER = 32;
	private static final int TAG = 16;  // Shows whether anything was changed on the way.
	private static final int HALF = 16;  // Of what both sides come to: a key for AES-128, and what it starts from.
	private static final Charset UTF_8 = Charset.forName("UTF-8");

	private Lock() {}

	/** {open, shut}. `open` stays on the phone, anybody may have `shut`. */
	public static String[] newLock() {
		try {
			KeyPair pair = newPair();
			byte[] shut = point((ECPublicKey) pair.getPublic());
			byte[] open = Arrays.copyOf(shut, POINT + NUMBER);
			putNumber(((ECPrivateKey) pair.getPrivate()).getS(), open, POINT);
			return new String[] {toBase64(open), toBase64(shut)};
		} catch (GeneralSecurityException | RuntimeException e) {
			return null;
		}
	}

	/** Only whoever has the `open` that goes with it can read what comes out. */
	public static String lock(String shut, String text) {
		byte[] to = fromBase64(shut);
		if (to == null || to.length != POINT || text == null) return null;
		try {
			KeyPair passing = newPair();  // Used once and forgotten.
			ECPrivateKey mine = (ECPrivateKey) passing.getPrivate();
			byte[] seen = point((ECPublicKey) passing.getPublic());
			byte[] both = agree(mine, publicKey(to, mine.getParams()), seen);
			byte[] said = text.getBytes(UTF_8);
			byte[] out = Arrays.copyOf(seen, POINT + said.length + TAG);
			aes(both, Cipher.ENCRYPT_MODE).doFinal(said, 0, said.length, out, POINT);
			return toBase64(out);
		} catch (GeneralSecurityException | RuntimeException e) {
			return null;
		}
	}

	public static String unlock(String open, String text) {
		byte[] key = fromBase64(open);
		byte[] all = fromBase64(text);
		if (key == null || key.length != POINT + NUMBER || all == null || all.length < POINT + TAG) return null;
		try {
			ECParameterSpec curve = ((ECPublicKey) newPair().getPublic()).getParams();
			BigInteger number = new BigInteger(1, Arrays.copyOfRange(key, POINT, POINT + NUMBER));
			if (number.signum() == 0 || number.compareTo(curve.getOrder()) >= 0) return null;
			ECPrivateKey mine = (ECPrivateKey) KeyFactory.getInstance("EC").generatePrivate(new ECPrivateKeySpec(number, curve));
			byte[] seen = Arrays.copyOf(all, POINT);
			byte[] said = aes(agree(mine, publicKey(seen, curve), seen), Cipher.DECRYPT_MODE).doFinal(all, POINT, all.length - POINT);
			return UTF_8.newDecoder().decode(ByteBuffer.wrap(said)).toString();  // Stops at anything that isn't text.
		} catch (GeneralSecurityException | CharacterCodingException | RuntimeException e) {
			return null;
		}
	}

	// --- The curve, P-256 -------------------------------------------------------------------------------------------

	private static KeyPair newPair() throws GeneralSecurityException {
		KeyPairGenerator maker = KeyPairGenerator.getInstance("EC");
		maker.initialize(new ECGenParameterSpec("secp256r1"));
		return maker.generateKeyPair();
	}

	private static byte[] point(ECPublicKey key) {
		byte[] out = new byte[POINT];
		out[0] = 4;
		putNumber(key.getW().getAffineX(), out, 1);
		putNumber(key.getW().getAffineY(), out, 1 + NUMBER);
		return out;
	}

	/** A number as exactly 32 bytes. Java leaves out zeros at the front, and may add one. */
	private static void putNumber(BigInteger number, byte[] out, int at) {
		byte[] short_ = number.toByteArray();
		int from = Math.max(0, short_.length - NUMBER);
		int size = short_.length - from;
		System.arraycopy(short_, from, out, at + NUMBER - size, size);
	}

	/** A point that isn't on the curve is refused here, because not every Java looks, and one could give the key away. */
	private static ECPublicKey publicKey(byte[] from, ECParameterSpec curve) throws GeneralSecurityException {
		if (from[0] != 4) throw new GeneralSecurityException("not a whole point");
		BigInteger p = ((ECFieldFp) curve.getCurve().getField()).getP();
		BigInteger x = new BigInteger(1, Arrays.copyOfRange(from, 1, 1 + NUMBER));
		BigInteger y = new BigInteger(1, Arrays.copyOfRange(from, 1 + NUMBER, POINT));
		BigInteger right = x.multiply(x).add(curve.getCurve().getA()).multiply(x).add(curve.getCurve().getB()).mod(p);
		if (x.compareTo(p) >= 0 || y.compareTo(p) >= 0 || !y.multiply(y).mod(p).equals(right)) {
			throw new GeneralSecurityException("not on the curve");
		}
		return (ECPublicKey) KeyFactory.getInstance("EC").generatePublic(new ECPublicKeySpec(new ECPoint(x, y), curve));
	}

	private static Cipher aes(byte[] both, int way) throws GeneralSecurityException {
		Cipher aes = Cipher.getInstance("AES/GCM/NoPadding");
		aes.init(way, new SecretKeySpec(both, 0, HALF, "AES"), new GCMParameterSpec(TAG * 8, both, HALF, HALF));
		return aes;
	}

	/** What both sides come to, in two halves. X9.63 with SHA-256, of which one round is enough. */
	private static byte[] agree(ECPrivateKey mine, ECPublicKey theirs, byte[] seen) throws GeneralSecurityException {
		KeyAgreement both = KeyAgreement.getInstance("ECDH");
		both.init(mine);
		both.doPhase(theirs, true);
		MessageDigest hash = MessageDigest.getInstance("SHA-256");
		hash.update(both.generateSecret());
		hash.update(new byte[] {0, 0, 0, 1});
		hash.update(seen);
		return hash.digest();
	}

	// --- Base64. Java's own is missing before Android 8, and Android's own is missing on a computer --------------------

	private static final String LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

	static String toBase64(byte[] in) {
		StringBuilder out = new StringBuilder((in.length + 2) / 3 * 4);
		for (int i = 0; i < in.length; i += 3) {
			int left = in.length - i;
			int three = (in[i] & 255) << 16 | (left > 1 ? (in[i + 1] & 255) << 8 : 0) | (left > 2 ? in[i + 2] & 255 : 0);
			out.append(LETTERS.charAt(three >> 18)).append(LETTERS.charAt(three >> 12 & 63));
			out.append(left > 1 ? LETTERS.charAt(three >> 6 & 63) : '=').append(left > 2 ? LETTERS.charAt(three & 63) : '=');
		}
		return out.toString();
	}

	/** Null for anything but whole base64, as Apple's is. */
	static byte[] fromBase64(String in) {
		if (in == null || in.isEmpty() || in.length() % 4 != 0) return null;
		int pad = in.endsWith("==") ? 2 : in.endsWith("=") ? 1 : 0;
		byte[] out = new byte[in.length() / 4 * 3 - pad];
		int bits = 0;
		for (int i = 0, at = 0; i < in.length(); i++) {
			int value = i >= in.length() - pad ? 0 : LETTERS.indexOf(in.charAt(i));
			if (value < 0) return null;
			bits = bits << 6 | value;
			if (i % 4 != 3) continue;
			for (int shift = 16; shift >= 0 && at < out.length; shift -= 8) out[at++] = (byte) (bits >> shift);
			bits = 0;
		}
		return out;
	}
}
