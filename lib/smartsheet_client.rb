# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

require_relative "smartsheet_error"

class SmartsheetClient
  attr_reader :request_count

  def initialize(base_url:, token:, integration_source:)
    @base_url = base_url
    @token = token
    @integration_source = integration_source
    @request_count = 0
  end

  def get(path)
    request(Net::HTTP::Get.new(uri(path)))
  end

  def post(path, body)
    req = Net::HTTP::Post.new(uri(path))
    req.body = JSON.generate(body)
    request(req)
  end

  def put(path, body)
    req = Net::HTTP::Put.new(uri(path))
    req.body = JSON.generate(body)
    request(req)
  end

  def delete(path)
    request(Net::HTTP::Delete.new(uri(path)))
  end

  private

  def uri(path)
    URI.join(@base_url.end_with?("/") ? @base_url : "#{@base_url}/", path.sub(%r{\A/}, ""))
  end

  def request(req)
    req["Authorization"] = "Bearer #{@token}"
    req["Content-Type"] = "application/json"
    req["smartsheet-integration-source"] = @integration_source

    @request_count += 1
    puts "[HTTP #{@request_count}] #{req.method} #{req.uri}"

    response = Net::HTTP.start(req.uri.host, req.uri.port, use_ssl: req.uri.scheme == "https") do |http|
      http.open_timeout = 10
      http.read_timeout = 60
      http.write_timeout = 60 if http.respond_to?(:write_timeout=)
      http.request(req)
    end

    parsed = response.body.to_s.empty? ? {} : JSON.parse(response.body)
    puts "[HTTP #{@request_count}] -> #{response.code}"
    return parsed if response.code.to_i.between?(200, 299)

    raise SmartsheetError, "Smartsheet API error #{response.code}: #{parsed}"
  end
end
