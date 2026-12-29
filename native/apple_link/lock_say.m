// Answers scripts/check_locks.py on a Mac, one line for each line, with the locks an iPhone uses.
// native/android_link/test/LockSay.java says the same for Android.
#import "lock.h"

int main(void) {
	@autoreleasepool {
		char *line = NULL;
		size_t room = 0;
		while (getline(&line, &room, stdin) > 0) {
			NSString *all = [@(line) stringByTrimmingCharactersInSet:NSCharacterSet.newlineCharacterSet];
			NSArray<NSString *> *w = [all componentsSeparatedByString:@" "];
			NSString *out = nil;
			if ([w[0] isEqual:@"new"]) {
				NSDictionary *pair = lock_ask(@"new_lock", @{});
				if (pair) out = [NSString stringWithFormat:@"%@ %@", pair[@"open"], pair[@"shut"]];
			} else if ([w[0] isEqual:@"lock"]) {
				NSData *text = [[NSData alloc] initWithBase64EncodedString:w[2] options:0];
				out = lock_ask(@"lock", @{@"shut": w[1], @"text": [[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding]})[@"text"];
			} else if ([w[0] isEqual:@"unlock"]) {
				NSString *text = lock_ask(@"unlock", @{@"open": w[1], @"text": w[2]})[@"text"];
				if (text) out = [@"=" stringByAppendingString:[[text dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0]];
			}
			printf("%s\n", (out ?: @"no").UTF8String);
			fflush(stdout);
		}
		free(line);
	}
	return 0;
}
