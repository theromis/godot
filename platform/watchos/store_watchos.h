/**************************************************************************/
/*  store_watchos.h                                                        */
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

#pragma once

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// The bridge between the engine's `WatchInAppPurchase` singleton and StoreKit 2, which only has a Swift API.
// The SwiftUI app installs `requestHandler`, which runs each request the engine makes, and calls `respond`
// with the answer. This header is part of the Swift bridging header, so it must not include C++ headers.
@interface GDTStoreWatchOS : NSObject

// Runs a request from the engine (on the main thread): its name and its arguments.
@property(class, nonatomic, copy, nullable) void (^requestHandler)(NSString *name, NSDictionary<NSString *, id> *data);

// Hands a StoreKit answer back to the engine, which emits it as the singleton's `response` signal.
// Values may be strings, numbers, booleans, and arrays and dictionaries of them.
+ (void)respond:(NSString *)name data:(NSDictionary<NSString *, id> *)data;

@end

NS_ASSUME_NONNULL_END
