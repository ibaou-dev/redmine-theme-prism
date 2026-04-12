require 'net/http'
require 'uri'
require 'json'

module RedminePipelineTracker
  module Services
    class JenkinsClient
      class ConnectionError < StandardError; end
      class AuthError       < StandardError; end

      def initialize(build_server)
        @base  = build_server.base_url_clean
        @user  = build_server.auth_user.to_s
        @token = build_server.auth_token.to_s
      end

      # Verifies connectivity and credentials.
      # Returns true on success, raises ConnectionError / AuthError on failure.
      def test_connection
        resp = http_get("#{@base}/api/json?tree=mode,nodeDescription")
        parse_response!(resp)
        true
      end

      # Returns an array of job/folder entries at the given folder path.
      # folder_path — e.g. "IRISH/test" or nil for the root.
      # Each entry: { name:, full_path:, type: ('folder'|'multibranch'|'pipeline'|'job'), url: }
      def list_jobs(folder_path = nil)
        api_url = folder_api_url(folder_path)
        resp    = http_get("#{api_url}?tree=jobs[name,url,color,_class]")
        data    = parse_response!(resp)
        (data['jobs'] || []).map { |j| normalize_job(j, folder_path) }
      end

      private

      # Builds the Jenkins API URL for a given folder path.
      def folder_api_url(folder_path)
        if folder_path.present?
          segments = folder_path.split('/').map { |s| "job/#{URI.encode_www_form_component(s)}" }
          "#{@base}/#{segments.join('/')}/api/json"
        else
          "#{@base}/api/json"
        end
      end

      def http_get(url)
        uri = URI(url)
        req = Net::HTTP::Get.new(uri)
        req.basic_auth(@user, @token) if @user.present?
        Net::HTTP.start(uri.host, uri.port,
                        use_ssl:      uri.scheme == 'https',
                        verify_mode:  OpenSSL::SSL::VERIFY_NONE,
                        open_timeout: 8,
                        read_timeout: 15) { |http| http.request(req) }
      rescue Errno::ECONNREFUSED, Errno::ETIMEDOUT, Errno::EHOSTUNREACH,
             Errno::ENETUNREACH, SocketError,
             Net::OpenTimeout, Net::ReadTimeout => e
        raise ConnectionError, "Cannot reach server: #{e.message}"
      end

      def parse_response!(resp)
        case resp.code.to_i
        when 200..299
          JSON.parse(resp.body)
        when 401, 403
          raise AuthError, "Authentication failed (HTTP #{resp.code})"
        else
          raise ConnectionError, "Unexpected HTTP #{resp.code}"
        end
      end

      # Maps a raw Jenkins job hash to our normalized format.
      def normalize_job(j, parent_path)
        full = [parent_path.presence, j['name']].compact.join('/')
        type = case j['_class'].to_s
               when /Folder/i                             then 'folder'
               when /MultiBranchProject|MultibranchPipeline/i then 'multibranch'
               when /WorkflowJob|Pipeline/i               then 'pipeline'
               else 'job'
               end
        { name: j['name'], full_path: full, type: type, url: j['url'] }
      end
    end
  end
end
