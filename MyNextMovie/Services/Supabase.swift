import Foundation
import Supabase

let minimumPasswordLength = 6
private let savedMoviesTable = "saved_movies"
private var activeSupabaseClient: SupabaseClient?

nonisolated struct SupabaseError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

nonisolated struct CloudSavedMovie: Codable, Equatable {
    let id: Int
    let title: String
    let overview: String
    let releaseDate: String
    let posterPath: String?
    let voteAverage: Double
    let genreIds: [Int]
    let savedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, overview
        case releaseDate = "release_date"
        case posterPath = "poster_path"
        case voteAverage = "vote_average"
        case genreIds = "genre_ids"
        case savedAt = "saved_at"
    }
}

private func requireSupabaseClient() throws -> SupabaseClient {
    if let activeSupabaseClient { return activeSupabaseClient }
    let key = supabaseAnonKey()
    guard let address = URL(string: supabaseURL()), address.host != nil,
          ["http", "https"].contains(address.scheme ?? ""), !key.isEmpty else {
        throw SupabaseError(message: "Missing Supabase keys. Add them to Config/Secrets.xcconfig.")
    }
    let client = SupabaseClient(supabaseURL: address, supabaseKey: key)
    activeSupabaseClient = client
    return client
}

func supabaseSignedInEmail() -> String {
    (try? requireSupabaseClient().auth.currentUser?.email) ?? ""
}

func signInToSupabase(email: String, password: String) async throws -> String {
    let client = try requireSupabaseClient()
    let session = try await client.auth.signIn(email: email, password: password)
    return session.user.email ?? email
}

func signUpToSupabase(email: String, password: String) async throws -> String {
    let client = try requireSupabaseClient()
    let result = try await client.auth.signUp(email: email, password: password)
    return result.session?.user.email ?? ""
}

func signOutOfSupabase() async throws {
    let client = try requireSupabaseClient()
    try? await client.auth.signOut()
}

let supabaseAccountService = AccountService(
    signedInEmail: supabaseSignedInEmail, signIn: signInToSupabase,
    signUp: signUpToSupabase, signOut: signOutOfSupabase
)

func fetchCloudSavedMovies() async throws -> [CloudSavedMovie] {
    let client = try requireSupabaseClient()
    return try await client.from(savedMoviesTable).select().order("saved_at", ascending: false).execute().value
}

func uploadCloudSavedMovies(_ cloudMovies: [CloudSavedMovie]) async throws {
    guard !cloudMovies.isEmpty else { return }
    let client = try requireSupabaseClient()
    try await client.from(savedMoviesTable)
        .upsert(cloudMovies, onConflict: "user_id,id", returning: .minimal, ignoreDuplicates: true)
        .execute()
}

func removeCloudSavedMovie(movieId: Int) async throws {
    let client = try requireSupabaseClient()
    try await client.from(savedMoviesTable).delete(returning: .minimal).eq("id", value: movieId).execute()
}

let supabaseSavedMoviesCloud = SavedMoviesCloud(
    fetchMovies: fetchCloudSavedMovies, uploadMovies: uploadCloudSavedMovies, removeMovie: removeCloudSavedMovie
)

nonisolated struct MovieWishRequest: Encodable {
    let wish: String
}

private nonisolated struct FunctionErrorPayload: Decodable {
    let message: String
}

func functionErrorMessage(statusCode: Int, data: Data) -> String {
    if let payload = try? JSONDecoder().decode(FunctionErrorPayload.self, from: data), !payload.message.isEmpty {
        return payload.message
    }
    return "The movie filter service returned HTTP \(statusCode)."
}

func parseWishWithAI(_ wish: String) async throws -> MovieFilters {
    let client = try requireSupabaseClient()
    guard client.auth.currentUser != nil else {
        throw SupabaseError(message: "Sign in to use AI search.")
    }
    let options = FunctionInvokeOptions(body: MovieWishRequest(wish: wish))
    do {
        return try await client.functions.invoke("movie-filters", options: options)
    } catch FunctionsError.httpError(let status, let data) {
        throw SupabaseError(message: functionErrorMessage(statusCode: status, data: data))
    }
}
