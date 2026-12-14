import Foundation
import Supabase

final class OrderService {
    static let shared = OrderService()

    private init() {}

    func fetchOrders() async throws -> [Order] {
        let client = try Backend.requireClient()
        return try await client
            .from("orders")
            .select()
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func createOrder(listingId: UUID, price: Int, quantity: Int) async throws -> Order {
        let client = try Backend.requireClient()
        let payload = NewOrder(
            listingId: listingId,
            price: price,
            quantity: quantity,
            pickupCode: Order.generatePickupCode(),
            status: .reserved
        )
        return try await client
            .from("orders")
            .insert(payload)
            .select()
            .single()
            .execute()
            .value
    }

    func markPickedUp(orderId: UUID) async throws -> Order {
        let client = try Backend.requireClient()
        return try await client
            .from("orders")
            .update(["status": OrderStatus.pickedUp.rawValue])
            .eq("id", value: orderId.uuidString)
            .select()
            .single()
            .execute()
            .value
    }
}
