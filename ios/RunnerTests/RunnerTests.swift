import Flutter
import UIKit
import XCTest
import StoreKit
import StoreKitTest
import RevenueCat

class RunnerTests: XCTestCase {
  func testExample() {}

  /// Opt-in setup for manually testing the signed-in app with local purchases.
  /// StoreKitTest is linked only into this test target, never the shipping app.
  @available(iOS 17.0, *)
  @MainActor
  func testPrepareLocalStoreKitPurchase() async throws {
    try XCTSkipUnless(
      ProcessInfo.processInfo.environment["DEENIFIED_STOREKIT_MANUAL_TEST"] == "1",
      "Run with the Runner StoreKit scheme to prepare local purchases."
    )
    let url = try XCTUnwrap(Bundle(for: RunnerTests.self)
      .url(forResource: "Deenified", withExtension: "storekit"))
    let session = try SKTestSession(contentsOf: url)
    session.disableDialogs = true
    defer { session.disableDialogs = false }
    session.timeRate = .realTime

    let expected: Set<String> = ["df_11.99_1m", "df_59.99_1y"]
    let products = try await Product.products(for: expected)
    XCTAssertEqual(Set(products.map(\.id)), expected)
    print("STOREKIT_CHECK: both local products loaded")

    // Wait for Flutter's normal initialization to link the signed-in account.
    for _ in 0..<100 {
      if Purchases.isConfigured && !Purchases.shared.isAnonymous { break }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
    try XCTSkipUnless(Purchases.isConfigured && !Purchases.shared.isAnonymous,
                     "Sign into the app before preparing this manual test.")

    let transaction = try await session.buyProduct(identifier: "df_11.99_1m")
    XCTAssertEqual(transaction.environment, .xcode)
    print("STOREKIT_CHECK: verified local test purchase created")

    // External StoreKit transactions arrive on an asynchronous SDK listener.
    // The first sync can return before that listener finishes posting the receipt.
    var customerInfo = try await Purchases.shared.syncPurchases()
    for _ in 0..<20 {
      if customerInfo.entitlements["Deenified Pro"]?.isActive == true { break }
      try await Task.sleep(nanoseconds: 500_000_000)
      customerInfo = try await Purchases.shared.customerInfo(fetchPolicy: .fetchCurrent)
    }
    XCTAssertTrue(customerInfo.entitlements["Deenified Pro"]?.isActive == true,
                  "RevenueCat must accept the local purchase for this test customer.")
    print("STOREKIT_CHECK: Deenified Pro active = \(customerInfo.entitlements["Deenified Pro"]?.isActive == true)")
  }
}
