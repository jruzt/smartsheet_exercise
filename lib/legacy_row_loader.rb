# frozen_string_literal: true

class LegacyRowLoader
  def initialize(sheet_service:, row_factory:, grouping_levels:, batch_size:)
    @sheet_service = sheet_service
    @row_factory = row_factory
    @grouping_levels = grouping_levels
    @batch_size = batch_size
  end

  def load(sheet_id:, column_map:, rows:)
    counters = Hash.new(0)
    load_group_level(sheet_id, column_map, rows, @grouping_levels, nil, {}, counters)
    counters
  end

  private

  def load_group_level(sheet_id, column_map, rows, remaining_levels, parent_id, path, counters)
    if remaining_levels.empty?
      rows.each_slice(@batch_size) do |slice|
        puts "Uploading #{slice.size} account rows#{parent_id.nil? ? '' : " under parent #{parent_id}"}"
        if parent_id.nil?
          slice.each do |account|
            @sheet_service.add_top_level_row(
              sheet_id,
              @row_factory.account_row(column_map: column_map, account: account)
            )
          end
        else
          @sheet_service.add_child_rows(
            sheet_id,
            parent_id,
            slice.map { |account| @row_factory.account_row(column_map: column_map, account: account) }
          )
        end
        counters["account"] += slice.size
      end
      return
    end

    level = remaining_levels.first
    rows.group_by { |row| row.fetch(level.to_sym) }.sort.each do |value, grouped_rows|
      next if blank?(value)

      next_path = path.merge(level => value)
      puts "Creating #{level} row: #{value} (#{grouped_rows.size} records)"
      row_payload = @row_factory.group_row(column_map: column_map, level: level, value: value, path: next_path)
      row_id = if parent_id.nil?
                 @sheet_service.add_top_level_row(sheet_id, row_payload)
               else
                 @sheet_service.add_child_row(sheet_id, parent_id, row_payload)
               end

      counters[level] += 1
      load_group_level(sheet_id, column_map, grouped_rows, remaining_levels.drop(1), row_id, next_path, counters)
      @sheet_service.set_total_formula(sheet_id, row_id, @row_factory.total_formula_cell(column_map: column_map))
    end
  end

  def blank?(value)
    value.nil? || value.to_s.strip.empty?
  end
end
