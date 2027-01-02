// The iPhone side of AppleLink: Game Center for playing together, iCloud for keeping homes safe.
// Everything asked for returns at once. What comes of it is queued and collected by take(), on Godot's own thread.
// Nothing here runs until the game asks, so a player who never opens these features never meets Apple's sign-in.
//
// asks:    start | invite {max} | code {group, max, host} | stop_looking | send {text, to, sure} | leave | share {text, image}
//          keep {key, text} | kept {key} | all_kept {starts} | forget {key} | publish {id, text} | visit {id} | unpublish {id}
//          ring {id, to, n} | bells_look {} | bells_ask {} | bells_try {} as if Apple had given a code | bells_set {all: [{id, to, kind, text}]}
//          new_lock {id} | lock {id, shut, text} | unlock {id, open, text}, see lock.h
//          phone {} | open_file {} | touch {hard 0 to 1}
//          age {quiet}: whether the player is 16 or over, by the age group of their Apple Account. See age.swift
//          stay {on}: friends are together by way of our own server, so the game wants half a minute when somebody looks at another app
// happens: signed_in {id, name, most} | sign_in_page | sign_in_failed {why, silent} | closed | looking_failed | match {players} | joined {id, name}
//          left {id} | heard {from, text} | failed | kept {key, text, found} | all_kept {all} | keeping {ok} | kept_changed {why, keys}
//          published {id} | visited {id, text, saved, found} | unpublished {id} | cloud_failed {about, id, code}
//          bells_may {may, asked}, whether the player lets the game show notifications | bells_set {ok, code} | bell_touched {kind}
//          bells_code {phone, code} once Apple has given this phone a code to send notifications to, or {phone, code "", why}
//          crafted {id, ok, open, shut, text}, the answer to the three about locks
//          age {says, quiet}, see game/friends/sixteen.gd
//          opened {url}, when the game was opened by a link such as teacuptide://visit/CODE. It comes without being asked for
//          shared {done, to} | share_failed | file {text, found, chosen}
//          phone {heat 0 to 3, saving, battery 0 to 1 or -1, charging, model, system, other_sound, less_motion, text,
//          used and room, in MB: the memory in use, and how much more iOS would give before it closes the game}
@import Foundation;
@import UIKit;
@import GameKit;
@import AVFAudio;
@import UniformTypeIdentifiers;
@import UserNotifications;
#if SHELLBOUND_CLOUDKIT
@import CloudKit;
#endif
#include "link.h"
#include "lock.h"
#include <objc/runtime.h>
#include <sys/utsname.h>
#include <mach/mach.h>
#include <os/proc.h>

static NSMutableArray<NSDictionary *> *happened;

static void tell(NSString *what, NSDictionary *more) {
	NSMutableDictionary *all = [NSMutableDictionary dictionaryWithDictionary:more ?: @{}];
	all[@"e"] = what;
	@synchronized(happened) {
		[happened addObject:all];
	}
}

// In C, !a, a == b and a && b are whole numbers, so @(a == b) reaches the game as 1. There 1 == true is a mistake that
// closes the finished app. Every yes or no goes through here instead. tests/apple_answers_test.gd looks for the others.
static NSNumber *yes(BOOL it) {
	return it ? @YES : @NO;
}

static NSDictionary *trouble(NSError *error) {
	return @{@"why": error.localizedDescription ?: @"", @"domain": error.domain ?: @"", @"code": @(error.code)};
}

// In age.swift.
extern void link_age(bool quiet, void *page, void (*say)(const char *says, bool quiet));

static void sayAge(const char *says, bool quiet) {
	tell(@"age", @{@"says": @(says), @"quiet": yes(quiet)});
}

static UIViewController *front(void) {
	UIViewController *top = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:UIWindowScene.class]) continue;
		for (UIWindow *window in ((UIWindowScene *)scene).windows) {
			if (window.rootViewController && (window.isKeyWindow || !top)) top = window.rootViewController;
		}
	}
	while (top.presentedViewController) top = top.presentedViewController;
	return top;
}

@interface AppleLinkSide : NSObject <GKLocalPlayerListener, GKMatchmakerViewControllerDelegate, GKMatchDelegate, UIDocumentPickerDelegate>
@property(nonatomic, strong) GKMatch *match;
@property(nonatomic) BOOL onOurLine;  // Friends are together by way of our own server, which this side doesn't see.
@property(nonatomic) NSInteger search;  // Counts them, so that the answer to one that was given up is known by its number.
@property(nonatomic) BOOL looking;
@property(nonatomic) BOOL listening;
@property(nonatomic, strong) NSTimer *waiting;
@property(nonatomic) double waited;
@property(nonatomic, weak) UIViewController *page;
@property(nonatomic) UIBackgroundTaskIdentifier staying;
@end

static const double SILENT_AFTER = 20.0;  // Seconds of the game being in front with no word from Apple.

@implementation AppleLinkSide

// --- Signing in ------------------------------------------------------------------------------------------------

- (void)start {
	__weak AppleLinkSide *me = self;
	if (GKLocalPlayer.localPlayer.isAuthenticated) {
		[self signedIn];
		return;
	}
	GKLocalPlayer.localPlayer.authenticateHandler = ^(UIViewController *page, NSError *error) {
		if (page) {
			// Apple may hand over the same page again while it is still up, as after a while in another app. UIKit ends the
			// app if a page is put up twice.
			if (page.presentingViewController || page.beingPresented) {
				me.page = page;
				return;
			}
			UIViewController *under = front();
			if (!under) {
				[me noSignIn:@{@"why": @"There was nowhere to show Apple's sign-in page."}];
				return;
			}
			me.page = page;
			tell(@"sign_in_page", nil);
			[under presentViewController:page animated:YES completion:nil];
		} else if (GKLocalPlayer.localPlayer.isAuthenticated) {
			[me signedIn];
		} else {
			[me noSignIn:trouble(error)];
		}
	};
	// Apple does not always call back: not on every phone with Game Center off, nor after every Cancel. So look as well.
	[self.waiting invalidate];
	self.waited = 0;
	self.waiting = [NSTimer timerWithTimeInterval:0.5 repeats:YES block:^(NSTimer *timer) { [me look]; }];
	[NSRunLoop.mainRunLoop addTimer:self.waiting forMode:NSRunLoopCommonModes];
}

- (void)look {
	if (GKLocalPlayer.localPlayer.isAuthenticated) {
		[self signedIn];
		return;
	}
	// Someone typing a password on Apple's page, or away in Settings, is not silence.
	if (self.page.presentingViewController || UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
	self.waited += 0.5;
	if (self.waited >= SILENT_AFTER) [self noSignIn:@{@"why": @"Game Center did not answer.", @"silent": @YES}];
}

- (void)noSignIn:(NSDictionary *)why {
	[self.waiting invalidate];
	self.waiting = nil;
	tell(@"sign_in_failed", why);
}

- (void)signedIn {
	[self.waiting invalidate];
	self.waiting = nil;
	GKLocalPlayer *player = GKLocalPlayer.localPlayer;
	if (!self.listening) {
		self.listening = YES;
		[player registerListener:self];
	}
	tell(@"signed_in", @{@"id": player.gamePlayerID ?: @"", @"name": player.displayName ?: @"",
		@"allowed": yes(!player.isMultiplayerGamingRestricted),
		@"personal": yes(!player.isUnderage && !player.isPersonalizedCommunicationRestricted),
		@"most": @([GKMatchRequest maxPlayersAllowedForMatchOfType:GKMatchTypePeerToPeer])});
}

// --- Finding each other ----------------------------------------------------------------------------------------

- (GKMatchRequest *)requestFor:(NSDictionary *)with {
	GKMatchRequest *request = [GKMatchRequest new];
	request.minPlayers = 2;
	request.maxPlayers = MAX(2, MIN(4, [with[@"max"] integerValue]));
	request.playerGroup = [with[@"group"] integerValue];
	request.inviteMessage = @"Come and see my home on the back of a giant crab.";
	return request;
}

- (void)invite:(NSDictionary *)with {
	GKMatchmakerViewController *page = [[GKMatchmakerViewController alloc] initWithMatchRequest:[self requestFor:with]];
	UIViewController *under = front();
	if (!page || !under) {
		tell(@"looking_failed", @{@"why": @"The invite page could not open."});
		return;
	}
	page.matchmakerDelegate = self;
	page.matchmakingMode = GKMatchmakingModeInviteOnly;
	page.canStartWithMinimumPlayers = YES;
	if (self.match) [page addPlayersToMatch:self.match];
	[under presentViewController:page animated:YES completion:nil];
}

// From here on, whatever still comes of an earlier search or invite is passed over.
- (NSInteger)nextNumber {
	self.looking = NO;
	self.search += 1;
	return self.search;
}

- (void)found:(GKMatch *)match error:(NSError *)error number:(NSInteger)number {
	if (number != self.search) {
		if (match != self.match) [match disconnect];
		return;
	}
	self.looking = NO;
	if (match) [self begin:match];
	else tell(@"looking_failed", trouble(error));
}

// Everyone who gives the same code is put together. Someone already playing lets the others in.
- (void)code:(NSDictionary *)with {
	if (self.looking) [GKMatchmaker.sharedMatchmaker cancel];
	NSInteger number = [self nextNumber];
	self.looking = YES;
	GKMatchRequest *request = [self requestFor:with];
	__weak AppleLinkSide *me = self;
	if (self.match) {
		[GKMatchmaker.sharedMatchmaker addPlayersToMatch:self.match matchRequest:request completionHandler:^(NSError *error) {
			if (number == me.search) {
				me.looking = NO;
				if (error) tell(@"looking_failed", trouble(error));
			}
		}];
		return;
	}
	[GKMatchmaker.sharedMatchmaker findMatchForRequest:request withCompletionHandler:^(GKMatch *match, NSError *error) {
		[me found:match error:error number:number];
	}];
}

// While friends are together and somebody looks at another app, iOS is asked not to stop this one at once. It gives about
// half a minute, in which the line stays open. After that the others keep the place: see friends/party.gd.
- (void)stayAWhile {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		self.staying = UIBackgroundTaskInvalid;
		NSNotificationCenter *news = NSNotificationCenter.defaultCenter;
		[news addObserverForName:UIApplicationDidEnterBackgroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
			if ((!self.match && !self.onOurLine) || self.staying != UIBackgroundTaskInvalid) return;
			self.staying = [UIApplication.sharedApplication beginBackgroundTaskWithName:@"visit" expirationHandler:^{ [self stayNoLonger]; }];
		}];
		[news addObserverForName:UIApplicationWillEnterForegroundNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
			[self stayNoLonger];
		}];
	});
}

- (void)stayNoLonger {
	if (self.staying == UIBackgroundTaskInvalid) return;
	[UIApplication.sharedApplication endBackgroundTask:self.staying];
	self.staying = UIBackgroundTaskInvalid;
}

- (void)begin:(GKMatch *)match {
	[self stayAWhile];
	if (match != self.match) {
		self.match.delegate = nil;
		[self.match disconnect];
	}
	self.match = match;
	match.delegate = self;
	tell(@"match", @{@"waiting_for": @(match.expectedPlayerCount)});
	for (GKPlayer *player in match.players) [self joined:player];  // Some may be in before this is listening.
}

- (void)joined:(GKPlayer *)player {
	tell(@"joined", @{@"id": player.gamePlayerID ?: @"", @"name": player.displayName ?: @""});
}

- (void)leave {
	[self nextNumber];
	[GKMatchmaker.sharedMatchmaker cancel];
	self.match.delegate = nil;
	[self.match disconnect];
	self.match = nil;
}

- (void)send:(NSDictionary *)with {
	if (!self.match) return;
	NSData *data = [with[@"text"] dataUsingEncoding:NSUTF8StringEncoding];
	GKMatchSendDataMode mode = [with[@"sure"] boolValue] ? GKMatchSendDataReliable : GKMatchSendDataUnreliable;
	NSError *error = nil;
	NSString *to = with[@"to"];
	BOOL sent = YES;
	if (to.length == 0) {
		sent = [self.match sendDataToAllPlayers:data withDataMode:mode error:&error];
	} else {
		for (GKPlayer *player in self.match.players) {
			if ([player.gamePlayerID isEqualToString:to]) sent = [self.match sendData:data toPlayers:@[player] dataMode:mode error:&error];
		}
	}
	if (!sent) tell(@"failed", trouble(error));
}

- (void)player:(GKPlayer *)player didAcceptInvite:(GKInvite *)invite {
	__weak AppleLinkSide *me = self;
	if (self.looking) [GKMatchmaker.sharedMatchmaker cancel];  // Our own search would take the place of this match if it ended later.
	NSInteger number = [self nextNumber];
	tell(@"accepted", @{@"name": invite.sender.displayName ?: @""});
	[GKMatchmaker.sharedMatchmaker matchForInvite:invite completionHandler:^(GKMatch *match, NSError *error) {
		[me found:match error:error number:number];
	}];
}

- (void)matchmakerViewControllerWasCancelled:(GKMatchmakerViewController *)page {
	[page dismissViewControllerAnimated:YES completion:nil];
	tell(@"closed", nil);
}

- (void)matchmakerViewController:(GKMatchmakerViewController *)page didFailWithError:(NSError *)error {
	[page dismissViewControllerAnimated:YES completion:nil];
	tell(@"looking_failed", trouble(error));
}

- (void)matchmakerViewController:(GKMatchmakerViewController *)page didFindMatch:(GKMatch *)match {
	[page dismissViewControllerAnimated:YES completion:nil];
	[self begin:match];
}

- (void)match:(GKMatch *)match player:(GKPlayer *)player didChangeConnectionState:(GKPlayerConnectionState)state {
	if (match != self.match) return;
	if (state == GKPlayerStateConnected) [self joined:player];
	else if (state == GKPlayerStateDisconnected) tell(@"left", @{@"id": player.gamePlayerID ?: @""});
}

- (void)match:(GKMatch *)match didReceiveData:(NSData *)data fromRemotePlayer:(GKPlayer *)player {
	if (match != self.match) return;
	NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
	if (text) tell(@"heard", @{@"from": player.gamePlayerID ?: @"", @"text": text});
}

- (void)match:(GKMatch *)match didFailWithError:(NSError *)error {
	if (match == self.match) tell(@"failed", trouble(error));
}

// With two people, Apple tries by itself to bring back someone whose line dropped.
- (BOOL)match:(GKMatch *)match shouldReinviteDisconnectedPlayer:(GKPlayer *)player {
	return YES;
}

// --- What the phone says about itself ----------------------------------------------------------------------------
// Heat, battery and memory are for the page testers can send. The rest is what its owner has asked of every app.

- (void)phone {
	UIDevice *device = UIDevice.currentDevice;
	device.batteryMonitoringEnabled = YES;
	struct utsname name;
	uname(&name);
	UIContentSizeCategory size = UIApplication.sharedApplication.preferredContentSizeCategory;
	double text = 1.0;
	if (UIContentSizeCategoryCompareToCategory(size, UIContentSizeCategoryExtraExtraExtraLarge) != NSOrderedAscending) text = 1.45;
	else if (UIContentSizeCategoryCompareToCategory(size, UIContentSizeCategoryExtraLarge) != NSOrderedAscending) text = 1.22;
	AVAudioSession *sound = AVAudioSession.sharedInstance;
	task_vm_info_data_t memory;
	mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
	double used = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&memory, &count) == KERN_SUCCESS ? memory.phys_footprint / 1048576.0 : 0;
	tell(@"phone", @{@"heat": @(NSProcessInfo.processInfo.thermalState), @"saving": yes(NSProcessInfo.processInfo.lowPowerModeEnabled),
		@"battery": @(device.batteryLevel), @"charging": yes(device.batteryState == UIDeviceBatteryStateCharging || device.batteryState == UIDeviceBatteryStateFull),
		@"model": @(name.machine), @"system": device.systemVersion,
		@"other_sound": yes(sound.otherAudioPlaying), @"less_motion": yes(UIAccessibilityIsReduceMotionEnabled()), @"text": @(text),
		@"used": @(used), @"room": @(os_proc_available_memory() / 1048576.0)});
}

// --- A tap in the hand ---------------------------------------------------------------------------------------------
// Apple's own feedback and not Core Haptics, because this one keeps quiet when System Haptics is off in the phone's settings.
// The phone is kept ready for a moment after each, so that the next comes at once.

- (void)touch:(NSDictionary *)with {
	static UIImpactFeedbackGenerator *light, *medium, *heavy;
	if (!light) {
		light = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
		medium = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
		heavy = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
	}
	NSNumber *said = with[@"hard"];
	double hard = [said isKindOfClass:NSNumber.class] ? MAX(0.0, MIN(1.0, said.doubleValue)) : 0.3;
	UIImpactFeedbackGenerator *hand = hard < 0.35 ? light : hard < 0.65 ? medium : heavy;
	[hand impactOccurredWithIntensity:0.4 + 0.6 * hard];
	[hand prepare];
}

- (void)share:(NSDictionary *)with {
	// `image` is a file of any kind. It keeps its name, and a picture shows at the top of the sheet.
	NSMutableArray *things = [NSMutableArray new];
	NSString *path = with[@"image"];
	if (path.length) {
		if (![NSFileManager.defaultManager isReadableFileAtPath:path]) {
			tell(@"share_failed", nil);
			return;
		}
		[things addObject:[NSURL fileURLWithPath:path]];
	}
	if ([with[@"text"] length]) [things addObject:with[@"text"]];
	UIViewController *under = front();
	if (!things.count || !under) {
		tell(@"share_failed", nil);
		return;
	}
	UIActivityViewController *page = [[UIActivityViewController alloc] initWithActivityItems:things applicationActivities:nil];
	page.completionWithItemsHandler = ^(UIActivityType to, BOOL done, NSArray *back, NSError *error) {
		if (error) tell(@"share_failed", trouble(error));
		else tell(@"shared", @{@"done": yes(done), @"to": to ?: @""});
	};
	// On an iPad the sheet needs somewhere to point at.
	page.popoverPresentationController.sourceView = under.view;
	page.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(under.view.bounds), CGRectGetMaxY(under.view.bounds) - 80, 1, 1);
	[under presentViewController:page animated:YES completion:nil];
}

// The player picks one file, from the Files app. Only that one is read, and never changed.
- (void)openFile {
	UIViewController *under = front();
	if (!under) {
		tell(@"file", @{@"chosen": @NO, @"found": @NO, @"text": @""});
		return;
	}
	UIDocumentPickerViewController *page = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeItem] asCopy:YES];
	page.delegate = self;
	[under presentViewController:page animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)page didPickDocumentsAtURLs:(NSArray<NSURL *> *)files {
	NSURL *file = files.firstObject;
	NSNumber *size = nil;
	[file getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
	// A home is under 100 KB. Someone may pick a film.
	NSString *text = size && size.longLongValue < 4000000 ? [NSString stringWithContentsOfURL:file encoding:NSUTF8StringEncoding error:nil] : nil;
	tell(@"file", @{@"chosen": @YES, @"found": yes(text != nil), @"text": text ?: @""});
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)page {
	tell(@"file", @{@"chosen": @NO, @"found": @NO, @"text": @""});
}

// --- Keeping things in the player's own iCloud -------------------------------------------------------------------
// Apple allows 1 MB and 1024 keys for one player. It costs neither the player's storage plan nor us anything.

- (void)listenToKept {
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		[NSNotificationCenter.defaultCenter addObserverForName:NSUbiquitousKeyValueStoreDidChangeExternallyNotification
				object:NSUbiquitousKeyValueStore.defaultStore queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
			NSInteger why = [note.userInfo[NSUbiquitousKeyValueStoreChangeReasonKey] integerValue];
			tell(@"kept_changed", @{@"why": why == NSUbiquitousKeyValueStoreInitialSyncChange ? @"first"
					: why == NSUbiquitousKeyValueStoreQuotaViolationChange ? @"full"
					: why == NSUbiquitousKeyValueStoreAccountChange ? @"account" : @"changed",
				@"keys": note.userInfo[NSUbiquitousKeyValueStoreChangedKeysKey] ?: @[]});
		}];
	});
}

- (void)keep:(NSDictionary *)with {
	[self listenToKept];
	if (![with[@"text"] isKindOfClass:NSString.class] || ![with[@"key"] isKindOfClass:NSString.class]) return;
	NSUbiquitousKeyValueStore *store = NSUbiquitousKeyValueStore.defaultStore;
	[store setString:with[@"text"] forKey:with[@"key"]];
	tell(@"keeping", @{@"key": with[@"key"], @"ok": yes([store synchronize])});
}

- (void)kept:(NSDictionary *)with {
	[self listenToKept];
	NSUbiquitousKeyValueStore *store = NSUbiquitousKeyValueStore.defaultStore;
	BOOL ok = [store synchronize];
	NSString *text = [store stringForKey:with[@"key"]];
	tell(@"kept", @{@"key": with[@"key"], @"found": yes(text != nil), @"text": text ?: @"", @"ok": yes(ok)});
}

// Everything whose key starts this way.
- (void)allKept:(NSDictionary *)with {
	[self listenToKept];
	NSUbiquitousKeyValueStore *store = NSUbiquitousKeyValueStore.defaultStore;
	BOOL ok = [store synchronize];
	NSMutableDictionary *all = [NSMutableDictionary new];
	[store.dictionaryRepresentation enumerateKeysAndObjectsUsingBlock:^(NSString *key, id value, BOOL *stop) {
		if ([key hasPrefix:with[@"starts"] ?: @""] && [value isKindOfClass:NSString.class]) all[key] = value;
	}];
	tell(@"all_kept", @{@"all": all, @"ok": yes(ok)});
}

- (void)forget:(NSDictionary *)with {
	[NSUbiquitousKeyValueStore.defaultStore removeObjectForKey:with[@"key"]];
	[NSUbiquitousKeyValueStore.defaultStore synchronize];
}

// --- Copies of homes that friends can visit ----------------------------------------------------------------------
// All are HomeCopy records, found by name. The names and what is in them are made in core/visits.gd.

#if SHELLBOUND_CLOUDKIT
- (CKDatabase *)homes {
	return [CKContainer containerWithIdentifier:@"iCloud.com.normiecore.shellbound"].publicCloudDatabase;
}

- (void)cloudFailed:(NSString *)about id:(NSString *)name error:(NSError *)error {
	NSMutableDictionary *all = [trouble(error) mutableCopy];
	all[@"about"] = about;
	all[@"id"] = name;
	tell(@"cloud_failed", all);
}

- (void)craft:(NSString *)what with:(NSDictionary *)with {
	NSMutableDictionary *out = [(lock_ask(what, with) ?: @{}) mutableCopy];
	out[@"ok"] = yes(out.count > 0);
	out[@"id"] = with[@"id"] ?: @"";
	tell(@"crafted", out);
}

- (void)publish:(NSDictionary *)with {
	NSString *name = with[@"id"];
	CKRecord *record = [[CKRecord alloc] initWithRecordType:@"HomeCopy" recordID:[[CKRecordID alloc] initWithRecordName:name]];
	record[@"home"] = [with[@"text"] dataUsingEncoding:NSUTF8StringEncoding];
	CKModifyRecordsOperation *work = [[CKModifyRecordsOperation alloc] initWithRecordsToSave:@[record] recordIDsToDelete:nil];
	work.savePolicy = CKRecordSaveAllKeys;  // The newest copy always replaces the one before.
	work.qualityOfService = NSQualityOfServiceUserInitiated;
	work.modifyRecordsCompletionBlock = ^(NSArray *saved, NSArray *gone, NSError *error) {
		if (error) {
			NSError *inner = error.userInfo[CKPartialErrorsByItemIDKey][record.recordID];
			[self cloudFailed:@"publish" id:name error:inner ?: error];
		} else tell(@"published", @{@"id": name});
	};
	[self.homes addOperation:work];
}

- (void)visit:(NSDictionary *)with {
	NSString *name = with[@"id"];
	[self.homes fetchRecordWithID:[[CKRecordID alloc] initWithRecordName:name] completionHandler:^(CKRecord *record, NSError *error) {
		if (record) {
			NSString *text = [[NSString alloc] initWithData:record[@"home"] ?: NSData.data encoding:NSUTF8StringEncoding];
			tell(@"visited", @{@"id": name, @"found": @YES, @"text": text ?: @"", @"saved": @(record.modificationDate.timeIntervalSince1970)});
		} else if ([error.domain isEqualToString:CKErrorDomain] && error.code == CKErrorUnknownItem) {
			tell(@"visited", @{@"id": name, @"found": @NO, @"text": @"", @"saved": @0});
		} else [self cloudFailed:@"visit" id:name error:error];
	}];
}

- (void)unpublish:(NSDictionary *)with {
	NSString *name = with[@"id"];
	[self.homes deleteRecordWithID:[[CKRecordID alloc] initWithRecordName:name] completionHandler:^(CKRecordID *gone, NSError *error) {
		if (error) [self cloudFailed:@"unpublish" id:name error:error];
		else tell(@"unpublished", @{@"id": name});
	}];
}

// --- Notifications ---------------------------------------------------------------------------------------------------
// Somebody who does something at a friend's rings a Bell: a record with a code that only the two know. Whoever lives there
// has asked iCloud to tell their phone of it, in words made here. Apple sends it, so nothing of ours has to run anywhere.
// Production takes a subscription only if one like it was made in Development and deployed. See docs/TESTFLIGHT.md.

- (void)ring:(NSDictionary *)with {
	NSString *name = with[@"id"];
	CKRecord *record = [[CKRecord alloc] initWithRecordType:@"Bell" recordID:[[CKRecordID alloc] initWithRecordName:name]];
	record[@"to"] = with[@"to"];
	record[@"n"] = @([with[@"n"] longLongValue]);
	CKModifyRecordsOperation *work = [[CKModifyRecordsOperation alloc] initWithRecordsToSave:@[record] recordIDsToDelete:nil];
	work.savePolicy = CKRecordSaveAllKeys;
	work.qualityOfService = NSQualityOfServiceUserInitiated;
	work.modifyRecordsCompletionBlock = ^(NSArray *saved, NSArray *gone, NSError *error) {
		if (error) {
			NSError *inner = error.userInfo[CKPartialErrorsByItemIDKey][record.recordID];
			[self cloudFailed:@"ring" id:name error:inner ?: error];
		} else tell(@"published", @{@"id": name});
	};
	[self.homes addOperation:work];
}

- (void)bellsLook {
	[UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *now) {
		BOOL may = now.authorizationStatus == UNAuthorizationStatusAuthorized || now.authorizationStatus == UNAuthorizationStatusProvisional;
		if (may) dispatch_async(dispatch_get_main_queue(), ^{ [UIApplication.sharedApplication registerForRemoteNotifications]; });
		tell(@"bells_may", @{@"may": yes(may), @"asked": yes(now.authorizationStatus != UNAuthorizationStatusNotDetermined)});
	}];
}

- (void)bellsTry {
	id<UIApplicationDelegate> app = UIApplication.sharedApplication.delegate;
	if ([app respondsToSelector:@selector(application:didRegisterForRemoteNotificationsWithDeviceToken:)])
		[app application:UIApplication.sharedApplication didRegisterForRemoteNotificationsWithDeviceToken:[@"try" dataUsingEncoding:NSUTF8StringEncoding]];
	else tell(@"bells_code", @{@"phone": @"apple", @"code": @"", @"why": @"the app doesn't take it"});
}

- (void)bellsAsk {
	UNAuthorizationOptions what = UNAuthorizationOptionAlert | UNAuthorizationOptionSound;
	[UNUserNotificationCenter.currentNotificationCenter requestAuthorizationWithOptions:what completionHandler:^(BOOL may, NSError *error) {
		[self bellsLook];
	}];
}

// All that this player wants to hear of. What is there already stays, and what is no longer wanted goes.
- (void)bellsSet:(NSDictionary *)with {
	NSMutableDictionary<NSString *, NSDictionary *> *wanted = [NSMutableDictionary new];
	for (NSDictionary *one in with[@"all"]) wanted[one[@"id"]] = one;
	CKDatabase *homes = self.homes;
	[homes fetchAllSubscriptionsWithCompletionHandler:^(NSArray<CKSubscription *> *there, NSError *error) {
		if (error) {
			tell(@"bells_set", @{@"ok": @NO, @"code": @(error.code)});
			return;
		}
		NSMutableArray<NSString *> *over = [NSMutableArray new];
		for (CKSubscription *one in there) {
			if (wanted[one.subscriptionID]) [wanted removeObjectForKey:one.subscriptionID];
			else [over addObject:one.subscriptionID];
		}
		if (!wanted.count && !over.count) {
			tell(@"bells_set", @{@"ok": @YES, @"code": @0});
			return;
		}
		NSMutableArray<CKSubscription *> *fresh = [NSMutableArray new];
		for (NSDictionary *one in wanted.allValues) {
			CKQuerySubscription *bell = [[CKQuerySubscription alloc] initWithRecordType:@"Bell" predicate:[NSPredicate predicateWithFormat:@"to == %@", one[@"to"]]
				subscriptionID:one[@"id"] options:CKQuerySubscriptionOptionsFiresOnRecordCreation | CKQuerySubscriptionOptionsFiresOnRecordUpdate];
			CKNotificationInfo *says = [CKNotificationInfo new];
			says.alertBody = one[@"text"];
			says.soundName = @"default";
			says.category = one[@"kind"];
			bell.notificationInfo = says;
			[fresh addObject:bell];
		}
		CKModifySubscriptionsOperation *work = [[CKModifySubscriptionsOperation alloc] initWithSubscriptionsToSave:fresh subscriptionIDsToDelete:over];
		work.qualityOfService = NSQualityOfServiceUserInitiated;
		// All of it can be said to have gone well with every single one refused, so each is asked about.
		__block NSError *refused = nil;
		work.perSubscriptionSaveBlock = ^(CKSubscriptionID name, CKSubscription *kept, NSError *why) {
			if (why) refused = why;
		};
		work.modifySubscriptionsCompletionBlock = ^(NSArray *saved, NSArray *gone, NSError *failed) {
			NSError *first = refused ?: [failed.userInfo[CKPartialErrorsByItemIDKey] allValues].firstObject ?: failed;
			tell(@"bells_set", @{@"ok": yes(first == nil), @"code": @(first.code), @"why": first.localizedDescription ?: @""});
		};
		[homes addOperation:work];
	}];
}
#endif

@end

// --- Opened by a link ----------------------------------------------------------------------------------------------

// Godot hands on what iOS tells the app to whoever has put themselves on its list, but keeps no link itself.
@interface AppleLinkOpened : NSObject <UIApplicationDelegate, UIWindowSceneDelegate, UNUserNotificationCenterDelegate>
@end

@implementation AppleLinkOpened

- (void)take:(NSSet<UIOpenURLContext *> *)links {
	for (UIOpenURLContext *link in links) {
		if (link.URL.absoluteString.length < 200) tell(@"opened", @{@"url": link.URL.absoluteString});
	}
}

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
	[self take:options.URLContexts];  // The game wasn't running.
}

- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)links {
	[self take:links];
}

// Whoever wants to hear of a touch on a notification has to say so before the app has started, or the one that starts it is
// lost. The button shows when a notification is held down. A notification that comes while the game is in front isn't
// shown, because nothing here says that it should be: the player sees for themselves.
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
	UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
	center.delegate = self;
	NSMutableSet *kinds = [NSMutableSet new];
	NSDictionary *buttons = @{@"visit": @"Join them", @"gift": @"See the gift", @"page": @"Read it", @"yes": @"See who", @"radio": @"Open the radio"};
	for (NSString *kind in buttons) {
		UNNotificationAction *button = [UNNotificationAction actionWithIdentifier:@"open" title:buttons[kind] options:UNNotificationActionOptionForeground];
		[kinds addObject:[UNNotificationCategory categoryWithIdentifier:kind actions:@[button] intentIdentifiers:@[] options:UNNotificationCategoryOptionNone]];
	}
	[center setNotificationCategories:kinds];
	return YES;
}

- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response withCompletionHandler:(void (^)(void))done {
	tell(@"bell_touched", @{@"kind": response.notification.request.content.categoryIdentifier ?: @""});
	done();
}

@end

// What iOS says after registerForRemoteNotifications. It tells only the app's own delegate, and Godot's doesn't hand it on
// (4.8, godot_app_delegate_apple_embedded.mm), so these two are put into Godot's own class.
static void has_code(id self, SEL what, UIApplication *application, NSData *token) {
	NSMutableString *code = [NSMutableString new];
	const unsigned char *bytes = token.bytes;
	for (NSUInteger i = 0; i < token.length; i++) [code appendFormat:@"%02x", bytes[i]];
	tell(@"bells_code", @{@"phone": @"apple", @"code": code});
}

static void has_no_code(id self, SEL what, UIApplication *application, NSError *error) {
	tell(@"bells_code", @{@"phone": @"apple", @"code": @"", @"why": error.localizedDescription ?: @""});
}

// Before the app starts, because the link that starts it is told only once. Godot's list is made in its +load, and all of
// those come before this.
__attribute__((constructor)) static void listen_for_links(void) {
	happened = [NSMutableArray new];
	Class godot = NSClassFromString(@"GDTAppDelegate");
	SEL add = NSSelectorFromString(@"addService:");
	if ([godot respondsToSelector:add]) ((void (*)(id, SEL, id))[godot methodForSelector:add])(godot, add, [AppleLinkOpened new]);
	if (godot) {
		class_addMethod(godot, @selector(application:didRegisterForRemoteNotificationsWithDeviceToken:), (IMP)has_code, "v@:@@");
		class_addMethod(godot, @selector(application:didFailToRegisterForRemoteNotificationsWithError:), (IMP)has_no_code, "v@:@@");
	}
}

bool link_ask(const char *what, const char *with) {
	static AppleLinkSide *side;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		side = [AppleLinkSide new];
	});
	NSString *name = @(what);
	NSData *text = [@(with) dataUsingEncoding:NSUTF8StringEncoding];
	NSDictionary *more = text ? [NSJSONSerialization JSONObjectWithData:text options:0 error:nil] : nil;  // Text that isn't whole gives none.
	if (![more isKindOfClass:NSDictionary.class]) return false;
	NSDictionary<NSString *, void (^)(void)> *all = @{
		@"start": ^{ [side start]; },
		@"invite": ^{ [side invite:more]; },
		@"code": ^{ [side code:more]; },
		@"stop_looking": ^{ [side nextNumber]; [GKMatchmaker.sharedMatchmaker cancel]; if (side.match) [GKMatchmaker.sharedMatchmaker finishMatchmakingForMatch:side.match]; },
		@"send": ^{ [side send:more]; },
		@"leave": ^{ [side leave]; },
		@"stay": ^{ side.onOurLine = [more[@"on"] boolValue]; [side stayAWhile]; },
		@"share": ^{ [side share:more]; },
		@"age": ^{
			bool quiet = [more[@"quiet"] boolValue];
			UIViewController *page = front();
			if (page) link_age(quiet, (__bridge void *)page, sayAge);
			else sayAge("none", quiet);
		},
		@"phone": ^{ [side phone]; },
		@"touch": ^{ [side touch:more]; },
		@"open_file": ^{ [side openFile]; },
		@"keep": ^{ [side keep:more]; },
		@"kept": ^{ [side kept:more]; },
		@"all_kept": ^{ [side allKept:more]; },
		@"forget": ^{ [side forget:more]; },
		@"keep_here": ^{  // A folder that is left out of the phone's backup, with all that is in it.
			if ([more[@"path"] isKindOfClass:NSString.class]) [[NSURL fileURLWithPath:more[@"path"] isDirectory:YES] setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:nil];
		},
#if SHELLBOUND_CLOUDKIT
		@"new_lock": ^{ [side craft:name with:more]; },
		@"lock": ^{ [side craft:name with:more]; },
		@"unlock": ^{ [side craft:name with:more]; },
		@"publish": ^{ [side publish:more]; },
		@"visit": ^{ [side visit:more]; },
		@"unpublish": ^{ [side unpublish:more]; },
		@"ring": ^{ [side ring:more]; },
		@"bells_look": ^{ [side bellsLook]; },
		@"bells_ask": ^{ [side bellsAsk]; },
		@"bells_try": ^{ [side bellsTry]; },
		@"bells_set": ^{ [side bellsSet:more]; },
#endif
	};
	void (^act)(void) = all[name];
	if (!act) return false;
	if (NSThread.isMainThread) act();
	else dispatch_async(dispatch_get_main_queue(), act);
	return true;
}

char *link_take(void) {
	if (!happened) return NULL;
	NSDictionary *next = nil;
	@synchronized(happened) {
		next = happened.firstObject;
		if (next) [happened removeObjectAtIndex:0];
	}
	if (!next) return NULL;
	NSData *data = [NSJSONSerialization isValidJSONObject:next] ? [NSJSONSerialization dataWithJSONObject:next options:0 error:nil] : nil;
	NSString *text = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{\"e\":\"failed\"}";
	return strdup(text.UTF8String);
}
