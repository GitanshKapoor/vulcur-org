using System;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using Grpc.Core;
using Microsoft.Extensions.Configuration;
using Npgsql;

namespace cartservice.cartstore
{
    /// <summary>
    /// PostgreSQL / AWS Aurora-compatible cart store using parameterized queries
    /// and standard environment variables (e.g. injected via External Secrets Operator).
    /// </summary>
    public class PostgresCartStore : ICartStore, IDisposable
    {
        private static readonly Regex SafeIdentifier = new(@"^[a-zA-Z_][a-zA-Z0-9_]*$", RegexOptions.Compiled);

        private readonly string _tableName;
        private readonly NpgsqlDataSource _dataSource;

        public PostgresCartStore(IConfiguration configuration)
        {
            string tableName = configuration["CART_TABLE_NAME"] ?? "cart_items";
            if (!SafeIdentifier.IsMatch(tableName))
            {
                throw new ArgumentException($"Invalid CART_TABLE_NAME: '{tableName}'");
            }
            _tableName = tableName;

            string connectionString = BuildConnectionString(configuration);
            _dataSource = NpgsqlDataSource.Create(connectionString);
        }

        private static string BuildConnectionString(IConfiguration configuration)
        {
            string explicitConn = configuration["POSTGRES_CONNECTION_STRING"];
            if (!string.IsNullOrEmpty(explicitConn))
            {
                return explicitConn;
            }

            string host = configuration["DB_HOST"];
            if (string.IsNullOrEmpty(host))
            {
                throw new InvalidOperationException("Either POSTGRES_CONNECTION_STRING or DB_HOST must be set.");
            }

            string port = configuration["DB_PORT"] ?? "5432";
            string database = configuration["DB_NAME"] ?? "vulcur";
            string username = configuration["DB_USER"] ?? "postgres";
            string password = configuration["DB_PASSWORD"] ?? string.Empty;
            string sslMode = configuration["DB_SSL_MODE"] ?? "Require";

            var builder = new NpgsqlConnectionStringBuilder
            {
                Host = host,
                Port = int.Parse(port),
                Database = database,
                Username = username,
                Password = password,
                SslMode = Enum.Parse<SslMode>(sslMode, ignoreCase: true)
            };

            return builder.ConnectionString;
        }

        public async Task AddItemAsync(string userId, string productId, int quantity)
        {
            try
            {
                string sql = $@"
                    INSERT INTO {_tableName} (user_id, product_id, quantity)
                    VALUES (@userId, @productId, @quantity)
                    ON CONFLICT (user_id, product_id)
                    DO UPDATE SET quantity = {_tableName}.quantity + EXCLUDED.quantity;";

                await using var cmd = _dataSource.CreateCommand(sql);
                cmd.Parameters.AddWithValue("userId", userId);
                cmd.Parameters.AddWithValue("productId", productId);
                cmd.Parameters.AddWithValue("quantity", quantity);

                await cmd.ExecuteNonQueryAsync();
            }
            catch (Exception ex)
            {
                throw new RpcException(
                    new Status(StatusCode.FailedPrecondition, $"Unable to access cart storage due to an internal error. {ex.Message}"));
            }
        }

        public async Task<Hipstershop.Cart> GetCartAsync(string userId)
        {
            var cart = new Hipstershop.Cart { UserId = userId };
            try
            {
                string sql = $"SELECT product_id, quantity FROM {_tableName} WHERE user_id = @userId;";
                await using var cmd = _dataSource.CreateCommand(sql);
                cmd.Parameters.AddWithValue("userId", userId);

                await using var reader = await cmd.ExecuteReaderAsync();
                while (await reader.ReadAsync())
                {
                    cart.Items.Add(new Hipstershop.CartItem
                    {
                        ProductId = reader.GetString(0),
                        Quantity = reader.GetInt32(1)
                    });
                }

                return cart;
            }
            catch (Exception ex)
            {
                throw new RpcException(
                    new Status(StatusCode.FailedPrecondition, $"Unable to access cart storage due to an internal error. {ex.Message}"));
            }
        }

        public async Task EmptyCartAsync(string userId)
        {
            try
            {
                string sql = $"DELETE FROM {_tableName} WHERE user_id = @userId;";
                await using var cmd = _dataSource.CreateCommand(sql);
                cmd.Parameters.AddWithValue("userId", userId);

                await cmd.ExecuteNonQueryAsync();
            }
            catch (Exception ex)
            {
                throw new RpcException(
                    new Status(StatusCode.FailedPrecondition, $"Unable to access cart storage due to an internal error. {ex.Message}"));
            }
        }

        public bool Ping()
        {
            try
            {
                using var cmd = _dataSource.CreateCommand("SELECT 1;");
                cmd.ExecuteScalar();
                return true;
            }
            catch (Exception)
            {
                return false;
            }
        }

        public void Dispose()
        {
            _dataSource.Dispose();
        }
    }
}
