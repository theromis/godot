/**************************************************************************/
/*  cloud_key_value.h                                                     */
/**************************************************************************/
/* The CloudKeyValue singleton: iCloud key-value storage                  */
/* (NSUbiquitousKeyValueStore) for Godot on watchOS (os_watchos.mm) and  */
/* iOS (the Bubble Stop plugin, tools/ios/cloud_key_value).              */
/* © 2026 Roman Vasilyev. MIT licence.                                    */
/**************************************************************************/

#pragma once

#include "core/object/class_db.h"
#include "core/object/object.h"

#ifdef __OBJC__
@class GDTCloudKeyValueObserver;
#else
typedef void GDTCloudKeyValueObserver;
#endif

class CloudKeyValue : public Object {
	GDCLASS(CloudKeyValue, Object);

	static CloudKeyValue *singleton;
	GDTCloudKeyValueObserver *observer = nullptr;

protected:
	static void _bind_methods();

public:
	static CloudKeyValue *get_singleton() { return singleton; }

	/// The string kept under the key ("" when there is none).
	String get_string(const String &p_key) const;
	/// Keeps the string under the key; iCloud uploads it when it sees fit.
	void set_string(const String &p_key, const String &p_value);
	void remove(const String &p_key);
	/// Asks iCloud to exchange changes now; false when iCloud is not available (signed out, no entitlement).
	bool synchronize();
	/// Emits "changed" with the keys another device changed, on the main thread.
	void notify_changed(const PackedStringArray &p_keys, int p_reason);

	CloudKeyValue();
	~CloudKeyValue();
};
