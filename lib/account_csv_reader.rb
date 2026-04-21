# frozen_string_literal: true

require "csv"

class AccountCsvReader
  def initialize(path:)
    @path = path
  end

  def read
    rows = CSV.read(@path, headers: true, header_converters: :symbol).map do |row|
      {
        company: row[:company].to_s.strip,
        sector: normalized_value(row[:sector]),
        arr: row[:arr].to_i,
        country: row[:country].to_s.strip,
        state: row[:state].to_s.strip,
        city: row[:city].to_s.strip,
        postal_code: row[:postal_code].to_s.strip,
        address: row[:address].to_s.strip
      }
    end

    raise "CSV file did not contain any rows" if rows.empty?

    rows
  end

  private

  def normalized_value(value)
    cleaned = value.to_s.strip
    cleaned.empty? ? nil : cleaned
  end
end
