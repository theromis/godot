/**************************************************************************/
/*  os_tvos.mm                                                            */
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

#import "os_tvos.h"

#import "display_server_tvos.h"

#ifdef TVOS_ENABLED

OS_TVOS *OS_TVOS::get_singleton() {
	return (OS_TVOS *)OS_AppleEmbedded::get_singleton();
}

OS_TVOS::OS_TVOS() :
		OS_AppleEmbedded() {
	DisplayServerTVOS::register_tvos_driver();
}

OS_TVOS::~OS_TVOS() {}

void OS_TVOS::initialize_core() {
	OS_AppleEmbedded::initialize_core();
}

String OS_TVOS::get_name() const {
	return "tvOS";
}

// tvOS apps cannot write to Documents, and their only local storage is the
// Caches folder, which the system can purge when the device runs low on
// space. `user://` lives there, so `is_userfs_persistent()` is false: keep
// data that must last in iCloud as well (Apple's guidance for tvOS).
String OS_TVOS::get_user_data_dir(const String &p_user_dir) const {
	static String ret;
	if (ret.is_empty()) {
		NSArray *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES);
		if (paths && [paths count] >= 1) {
			ret.append_utf8([[paths firstObject] UTF8String]);
			ret = ret.path_join("user");
		}
	}
	return ret;
}

bool OS_TVOS::is_userfs_persistent() const {
	return false;
}

#endif // TVOS_ENABLED
