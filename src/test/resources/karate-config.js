// Pick the target with -Dkarate.env=local|public (default: public).
function fn() {
  var env = karate.env || 'public';
  var urls = {
    local: 'http://localhost:8080/v2',  // docker run -p 8080:8080 -e SWAGGER_BASE_PATH=/v2 swaggerapi/petstore:1.0.9
    public: 'https://petstore.swagger.io/v2'
  };
  if (!urls[env]) karate.fail('Unknown karate.env: ' + env + ' (use local or public)');

  // The public server is eventually consistent: reads right after a write can 404.
  karate.configure('retry', { count: 10, interval: 2000 });
  karate.configure('connectTimeout', 10000);
  karate.configure('readTimeout', 30000);

  return {
    env: env,
    baseUrl: urls[env],
    // The API lets the client choose IDs and the data is shared, so use a random 31-bit id
    // per feature. Not wider: Karate JS numbers are doubles and a long id prints as 4.1E11 in URL paths.
    newId: function() {
      return java.util.UUID.randomUUID().hashCode() & 0x7fffffff;
    }
  };
}
