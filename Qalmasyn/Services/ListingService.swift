import Foundation
import Supabase

final class ListingService {
    static let shared = ListingService()

    private init() {}

    func fetchListings() async throws -> [Listing] {
        let client = try Backend.requireClient()
        return try await client
            .from("listings")
            .select()
            .order("pickup_until", ascending: true)
            .execute()
            .value
    }

    func fetchListing(id: UUID) async throws -> Listing {
        let client = try Backend.requireClient()
        return try await client
            .from("listings")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
    }

    func createListing(_ listing: NewListing) async throws -> Listing {
        let client = try Backend.requireClient()
        return try await client
            .from("listings")
            .insert(listing)
            .select()
            .single()
            .execute()
            .value
    }
}
