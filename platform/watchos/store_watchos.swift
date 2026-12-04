/**************************************************************************/
/*  store_watchos.swift                                                    */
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


import Foundation
import StoreKit

/// Runs the engine's in-app purchase requests (the `WatchInAppPurchase` singleton) through StoreKit 2 and hands the
/// answers back through `GDTStoreWatchOS.respond`. The names and keys follow the iOS StoreKit plugin
/// (`IOSInAppPurchase`), so a game's script can talk to both the same way.
@MainActor
enum StoreBridge {
	private static var updates: Task<Void, Never>?

	static func install() {
		GDTStoreWatchOS.requestHandler = { name, data in
			let productIDs = data["productIDs"] as? [String] ?? []
			let productID = data["productID"] as? String ?? ""
			MainActor.assumeIsolated {
				_ = Task { @MainActor in
					await handle(name, productIDs: productIDs, productID: productID)
				}
			}
		}
	}

	private static func respond(_ name: String, _ data: [String: Any]) {
		GDTStoreWatchOS.respond(name, data: data)
	}

	private static func handle(_ name: String, productIDs: [String], productID: String) async {
		switch name {
		case "products":
			do {
				let products = try await Product.products(for: productIDs)
				respond(name, [
					"result": "success",
					"products": products.map { ["id": $0.id, "displayName": $0.displayName, "displayPrice": $0.displayPrice] },
				])
			} catch {
				respond(name, ["result": "error", "error": error.localizedDescription])
			}
		case "purchase":
			do {
				guard let product = try await Product.products(for: [productID]).first else {
					respond(name, ["result": "error", "productID": productID, "error": "Unknown product"])
					return
				}
				switch try await product.purchase() {
				case .success(.verified(let transaction)):
					await transaction.finish()
					respond(name, ["result": "success", "productID": productID])
				case .success(.unverified(_, let error)):
					respond(name, ["result": "unverified", "productID": productID, "error": error.localizedDescription])
				case .userCancelled:
					respond(name, ["result": "cancelled", "productID": productID])
				case .pending:
					respond(name, ["result": "pending", "productID": productID])
				@unknown default:
					respond(name, ["result": "unknown", "productID": productID])
				}
			} catch {
				respond(name, ["result": "error", "productID": productID, "error": error.localizedDescription])
			}
		case "purchasedProducts":
			var owned: [String] = []
			for await entitlement in Transaction.currentEntitlements {
				if case .verified(let transaction) = entitlement, transaction.revocationDate == nil {
					owned.append(transaction.productID)
				}
			}
			respond(name, ["result": "success", "productIDs": owned])
		case "appStoreSync":
			do {
				try await AppStore.sync()
				respond(name, ["result": "success"])
			} catch {
				respond(name, ["result": "error", "error": error.localizedDescription])
			}
		case "startUpdateTask":
			if updates == nil {
				// Purchases finished outside the app (Ask to Buy, another device) arrive here.
				updates = Task { @MainActor in
					for await update in Transaction.updates {
						if case .verified(let transaction) = update {
							await transaction.finish()
							if transaction.revocationDate == nil {
								respond("purchase", ["result": "success", "productID": transaction.productID])
							}
						}
					}
				}
			}
			respond(name, ["result": "success"])
		default:
			respond(name, ["result": "error", "error": "Unknown request \(name)"])
		}
	}
}
