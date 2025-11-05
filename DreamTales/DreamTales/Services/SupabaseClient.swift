//
//  SupabaseClient.swift
//  DreamTales
//
//  Created on 2025-11-03
//

import Foundation
import Supabase

class SupabaseClient {
    static let shared = SupabaseClient()

    let client: Supabase.SupabaseClient

    private init() {
        // Initialize Supabase client with configuration
        client = Supabase.SupabaseClient(
            supabaseURL: URL(string: SupabaseConfig.url)!,
            supabaseKey: SupabaseConfig.anonKey,
            options: SupabaseClientOptions(
                db: SupabaseClientOptions.DatabaseOptions(
                    schema: "public"
                ),
                auth: SupabaseClientOptions.AuthOptions(
                    autoRefreshToken: true
                ),
                global: SupabaseClientOptions.GlobalOptions(
                    headers: ["apikey": SupabaseConfig.anonKey]
                )
            )
        )
    }

    // MARK: - Convenience Methods

    var auth: AuthClient {
        client.auth
    }

    var storage: SupabaseStorageClient {
        client.storage
    }

    var functions: FunctionsClient {
        client.functions
    }

    // Use client.from(_:) for table access
    // Use client.rpc(_:params:) for stored procedures
    // Use client.schema(_:) for custom schemas
}
