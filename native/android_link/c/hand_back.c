// Gives memory that the game has let go of back to the phone. Android's own store of memory keeps some of it for later, and
// counts it as the game's, so that a small phone closes the game sooner. Java has no way to ask for this.
// scripts/export-android.sh compiles it, AndroidLink.java calls it. It may take a tenth of a second, so never on the game's thread.
#include <jni.h>
#include <malloc.h>

JNIEXPORT jboolean JNICALL Java_com_teacuptide_link_AndroidLink_purge(JNIEnv *env, jclass of) {
#ifdef M_PURGE_ALL
	if (mallopt(M_PURGE_ALL, 0)) return JNI_TRUE;  // Since Android 14. Older ones say no.
#endif
	return mallopt(M_PURGE, 0) ? JNI_TRUE : JNI_FALSE;
}
