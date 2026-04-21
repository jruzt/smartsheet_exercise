# frozen_string_literal: true

class EnvLoader
  def self.load!(path)
    return unless File.exist?(path)

    File.readlines(path, chomp: true).each do |line|
      next if line.strip.empty? || line.strip.start_with?("#")

      key, value = line.split("=", 2)
      next if key.nil? || value.nil?

      ENV[key] ||= value
    end
  end
end
