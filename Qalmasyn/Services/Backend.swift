import Foundation
import Supabase

enum Backend {
    static let client: SupabaseClient? = {
        guard let link = Bundle.main.object(forInfoDictionaryKey: "SupabaseURL") as? String,
              let key = Bundle.main.object(forInfoDictionaryKey: "SupabaseKey") as? String,
              let url = URL(string: link),
              !key.isEmpty else {
            return nil
        }
        return SupabaseClient(supabaseURL: url, supabaseKey: key)
    }()
}
