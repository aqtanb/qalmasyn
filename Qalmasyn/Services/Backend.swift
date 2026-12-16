import Foundation
import Supabase

enum BackendError: LocalizedError {
    case notConfigured

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Supabase is not configured. Check Config/Secrets.xcconfig."
        }
    }
}

enum Backend {
    static let client: SupabaseClient? = {
        guard let link = Bundle.main.object(forInfoDictionaryKey: "SupabaseURL") as? String,
              let key = Bundle.main.object(forInfoDictionaryKey: "SupabaseKey") as? String,
              let url = URL(string: link),
              !key.isEmpty else {
            return nil
        }
        return SupabaseClient(
            supabaseURL: url,
            supabaseKey: key,
            options: SupabaseClientOptions(
                auth: .init(emitLocalSessionAsInitialSession: true)
            )
        )
    }()

    static func requireClient() throws -> SupabaseClient {
        guard let client else {
            throw BackendError.notConfigured
        }
        return client
    }
}
