/**************************************************************************/
/*  watch_in_app_purchase.mm                                               */
/**************************************************************************/
/*                         This file is part of:                          */
/*                             GODOT ENGINE                               */
/*                        https://godotengine.org                         */
/**************************************************************************/
/* Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md). */
/* Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.                  */
/*                                                                        */
/* Permission is hereby granted, free of charge, to any person obtaining  */
/* a copy of this software and associated documentation files (the        */
/* "Software"), to deal in the Software without restriction, including    */
/* without limitation the rights to use, copy, modify, merge, publish,    */
/* distribute, sublicense, and/or sell copies of the Software, and to     */
/* permit persons to whom the Software is furnished to do so, subject to  */
/* the following conditions:                                              */
/*                                                                        */
/* The above copyright notice and this permission notice shall be         */
/* included in all copies or substantial portions of the Software.        */
/*                                                                        */
/* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,        */
/* EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF     */
/* MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. */
/* IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY   */
/* CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,   */
/* TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE      */
/* SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.                 */
/**************************************************************************/

#import "watch_in_app_purchase.h"

#import "store_watchos.h"

#include "core/object/callable_mp.h"
#include "core/variant/array.h"

#import <Foundation/Foundation.h>

static id _to_ns(const Variant &p_value);

static NSDictionary<NSString *, id> *_dictionary_to_ns(const Dictionary &p_dict) {
	NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary dictionary];
	for (const KeyValue<Variant, Variant> &kv : p_dict) {
		id value = _to_ns(kv.value);
		if (value) {
			result[[NSString stringWithUTF8String:String(kv.key).utf8().get_data()]] = value;
		}
	}
	return result;
}

static id _to_ns(const Variant &p_value) {
	switch (p_value.get_type()) {
		case Variant::BOOL:
			return @(bool(p_value));
		case Variant::INT:
			return @(int64_t(p_value));
		case Variant::FLOAT:
			return @(double(p_value));
		case Variant::STRING:
		case Variant::STRING_NAME:
			return [NSString stringWithUTF8String:String(p_value).utf8().get_data()];
		case Variant::ARRAY:
		case Variant::PACKED_STRING_ARRAY: {
			Array array = p_value;
			NSMutableArray *result = [NSMutableArray arrayWithCapacity:array.size()];
			for (const Variant &item : array) {
				id value = _to_ns(item);
				if (value) {
					[result addObject:value];
				}
			}
			return result;
		}
		case Variant::DICTIONARY:
			return _dictionary_to_ns(p_value);
		default:
			return nil;
	}
}

static Variant _from_ns(id p_value) {
	if ([p_value isKindOfClass:[NSString class]]) {
		return String::utf8([(NSString *)p_value UTF8String]);
	}
	if ([p_value isKindOfClass:[NSNumber class]]) {
		NSNumber *number = p_value;
		if (number == (id)kCFBooleanTrue || number == (id)kCFBooleanFalse) {
			return bool(number.boolValue);
		}
		if (CFNumberIsFloatType((CFNumberRef)number)) {
			return number.doubleValue;
		}
		return number.longLongValue;
	}
	if ([p_value isKindOfClass:[NSArray class]]) {
		Array result;
		for (id item in (NSArray *)p_value) {
			result.push_back(_from_ns(item));
		}
		return result;
	}
	if ([p_value isKindOfClass:[NSDictionary class]]) {
		Dictionary result;
		NSDictionary *dict = p_value;
		for (id key in dict) {
			result[_from_ns(key)] = _from_ns(dict[key]);
		}
		return result;
	}
	return Variant();
}

static void (^_request_handler)(NSString *, NSDictionary<NSString *, id> *) = nil;

@implementation GDTStoreWatchOS

+ (void (^)(NSString *, NSDictionary<NSString *, id> *))requestHandler {
	return _request_handler;
}

+ (void)setRequestHandler:(void (^)(NSString *, NSDictionary<NSString *, id> *))handler {
	_request_handler = [handler copy];
}

+ (void)respond:(NSString *)name data:(NSDictionary<NSString *, id> *)data {
	WatchInAppPurchase *store = WatchInAppPurchase::get_singleton();
	if (!store) {
		return;
	}
	// Emitted between main loop iterations, as other deferred calls are.
	callable_mp(store, &WatchInAppPurchase::emit_response).call_deferred(String::utf8(name.UTF8String), Dictionary(_from_ns(data)));
}

@end

WatchInAppPurchase *WatchInAppPurchase::singleton = nullptr;

void WatchInAppPurchase::_bind_methods() {
	ClassDB::bind_method(D_METHOD("request", "name", "data"), &WatchInAppPurchase::request, DEFVAL(Dictionary()));
	ADD_SIGNAL(MethodInfo("response", PropertyInfo(Variant::STRING, "name"), PropertyInfo(Variant::DICTIONARY, "data")));
}

Error WatchInAppPurchase::request(const String &p_name, const Dictionary &p_data) {
	if (!_request_handler) {
		return ERR_UNAVAILABLE;
	}
	_request_handler([NSString stringWithUTF8String:p_name.utf8().get_data()], _dictionary_to_ns(p_data));
	return OK;
}

void WatchInAppPurchase::emit_response(const String &p_name, const Dictionary &p_data) {
	emit_signal(SNAME("response"), p_name, p_data);
}

WatchInAppPurchase::WatchInAppPurchase() {
	singleton = this;
}

WatchInAppPurchase::~WatchInAppPurchase() {
	if (singleton == this) {
		singleton = nullptr;
	}
}
