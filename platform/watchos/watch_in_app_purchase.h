/**************************************************************************/
/*  watch_in_app_purchase.h                                                */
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

#include "core/object/class_db.h"
#include "core/object/object.h"
#include "core/variant/dictionary.h"

// In-app purchases through StoreKit 2, exposed as the engine singleton `WatchInAppPurchase`.
// It follows the request/response protocol of the iOS StoreKit plugin (`IOSInAppPurchase`), so scripts can share
// the same code: `request(name, data)` starts a request and returns OK, and the answer arrives later through the
// `response(name, data)` signal. Requests: "products" {productIDs}, "purchase" {productID}, "purchasedProducts",
// "appStoreSync" and "startUpdateTask" (purchases finished elsewhere arrive as "purchase" responses).
class WatchInAppPurchase : public Object {
	GDCLASS(WatchInAppPurchase, Object);

	static WatchInAppPurchase *singleton;

protected:
	static void _bind_methods();

public:
	static WatchInAppPurchase *get_singleton() { return singleton; }

	Error request(const String &p_name, const Dictionary &p_data);
	void emit_response(const String &p_name, const Dictionary &p_data);

	WatchInAppPurchase();
	~WatchInAppPurchase();
};
