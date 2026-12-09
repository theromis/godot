/**************************************************************************/
/*  cloud_key_value.mm                                                    */
/**************************************************************************/
/* © 2026 Roman Vasilyev. MIT licence.                                    */
/**************************************************************************/

#include "cloud_key_value.h"

#import <Foundation/Foundation.h>

CloudKeyValue *CloudKeyValue::singleton = nullptr;

@interface GDTCloudKeyValueObserver : NSObject
@end

@implementation GDTCloudKeyValueObserver

- (instancetype)init {
	self = [super init];
	if (self) {
		[[NSNotificationCenter defaultCenter] addObserver:self
												 selector:@selector(changed:)
													 name:NSUbiquitousKeyValueStoreDidChangeExternallyNotification
												   object:[NSUbiquitousKeyValueStore defaultStore]];
	}
	return self;
}

- (void)dealloc {
	[[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)changed:(NSNotification *)notification {
	NSNumber *reason = notification.userInfo[NSUbiquitousKeyValueStoreChangeReasonKey];
	NSArray<NSString *> *keys = notification.userInfo[NSUbiquitousKeyValueStoreChangedKeysKey];
	PackedStringArray changed;
	for (NSString *key in keys) {
		changed.push_back(String::utf8(key.UTF8String));
	}
	int why = reason ? reason.intValue : -1;
	CloudKeyValue *store = CloudKeyValue::get_singleton();
	if (store) {
		// The notification comes on a background queue: hand it to the main loop.
		store->call_deferred("notify_changed", changed, why);
	}
}

@end

void CloudKeyValue::_bind_methods() {
	ClassDB::bind_method(D_METHOD("get_string", "key"), &CloudKeyValue::get_string);
	ClassDB::bind_method(D_METHOD("set_string", "key", "value"), &CloudKeyValue::set_string);
	ClassDB::bind_method(D_METHOD("remove", "key"), &CloudKeyValue::remove);
	ClassDB::bind_method(D_METHOD("synchronize"), &CloudKeyValue::synchronize);
	ClassDB::bind_method(D_METHOD("notify_changed", "keys", "reason"), &CloudKeyValue::notify_changed);
	// reason: 0 server change, 1 initial sync, 2 quota violation, 3 account change (NSUbiquitousKeyValueStore*Change).
	ADD_SIGNAL(MethodInfo("changed", PropertyInfo(Variant::PACKED_STRING_ARRAY, "keys"), PropertyInfo(Variant::INT, "reason")));
}

String CloudKeyValue::get_string(const String &p_key) const {
	NSString *value = [[NSUbiquitousKeyValueStore defaultStore] stringForKey:[NSString stringWithUTF8String:p_key.utf8().get_data()]];
	return value ? String::utf8(value.UTF8String) : String();
}

void CloudKeyValue::set_string(const String &p_key, const String &p_value) {
	[[NSUbiquitousKeyValueStore defaultStore] setString:[NSString stringWithUTF8String:p_value.utf8().get_data()]
												 forKey:[NSString stringWithUTF8String:p_key.utf8().get_data()]];
}

void CloudKeyValue::remove(const String &p_key) {
	[[NSUbiquitousKeyValueStore defaultStore] removeObjectForKey:[NSString stringWithUTF8String:p_key.utf8().get_data()]];
}

bool CloudKeyValue::synchronize() {
	return [[NSUbiquitousKeyValueStore defaultStore] synchronize];
}

void CloudKeyValue::notify_changed(const PackedStringArray &p_keys, int p_reason) {
	emit_signal(SNAME("changed"), p_keys, p_reason);
}

CloudKeyValue::CloudKeyValue() {
	singleton = this;
	observer = [[GDTCloudKeyValueObserver alloc] init];
	// Fetches what other devices stored while the app was closed; "changed" follows with reason 1.
	[[NSUbiquitousKeyValueStore defaultStore] synchronize];
}

CloudKeyValue::~CloudKeyValue() {
	observer = nil;
	if (singleton == this) {
		singleton = nullptr;
	}
}
