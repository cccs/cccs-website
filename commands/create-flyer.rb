usage       'create-flyer eventnode [outputdir]'
aliases     :cf
summary     'creates svg for flyer'
description 'Create SVG file with content of given event'


class CreateFlyer < ::Nanoc::CLI::CommandRunner
  require 'rqrcode'
  require 'pathname'

  def get_qr(data)
    qr = nil
    size = 7
    while (!qr)
      begin
        qr = RQRCode::QRCode.new(data, :size => size, :level => :l)
      rescue RQRCodeCore::QRCodeRunTimeError
        qr = nil
        size = size + 1
      end
    end
    qr
  end

  def process_template(template_name, output_name, data)
    # Read template
    file = File.open(template_name, "r:UTF-8")
    template = file.read
    file.close()
    # Replace in template
    template.gsub!('${title}', data[:title])
    template.gsub!('${date}', data[:date].strftime("%d.%m.%Y, %H:%M"))
    template.gsub!('${speakers}', data[:speakers].join(', '))
    template.gsub!('${location.name}', data[:location_name].join(", "))
    template.gsub!('${location.address}', data[:location_address].join(", "))
    template.gsub!('${location.geo}', data[:location_geo])
    template.gsub!('${qrcode}', "#{data[:qr_img].to_data_url}")
    for i in 0..5 do
      template.gsub!("${calendar.#{i}}", data[:calendar][i] || "")
    end
    template.gsub!('${abstract}', data[:abstract])
    # Output
    File.open(output_name, 'w:UTF-8') {|f| f.write(template) }
  end

  def svg_to_pdf(svg_name, pdf_name)
    system('inkscape', svg_name, "--export-filename=#{pdf_name}")
  end

  def allow_creation(filename)
    if File.exist?(filename)
      puts "Skipping creation of #{filename} (file already exists)"
      false
    else
      true
    end
  end

  def run
    # Check arguments
    if arguments.length<1
      puts command.help
      exit 1
    end
    # Get node, check type
    site = self.load_site
    nodename = sanitize_path(arguments[0])
    event = site.items.object_with_identifier(nodename)
    if !event
      puts "Node #{nodename} not found"
      exit 1
    end
    event_attributes = event.attributes
    if event_attributes[:kind] != 'event'
      puts "Node #{nodename} is not an event"
      exit 1
    end
    # Get output dir
    outputdir = if arguments.length>1
                  Pathname.new(arguments[1])
                else
                  Pathname.new(event_attributes[:filename]).dirname
                end
    # Collect data
    merge_item_location_data(event_attributes[:location], site.items.object_with_identifier('/_data/locations/').attributes)
    calculate_to_date(event_attributes)
    Nanoc::Core::Compiler.compile(site)
    event_path = event.identifier.to_s
    compiled_path = File.join(site.config[:output_dir], event_path.delete_prefix('/'), 'index.html')
    data = {}
    data[:title] = event_attributes[:title]
    data[:date] = event_attributes[:startdate]
    data[:speakers] = event_attributes[:speakers].map { |s| if s[:affiliation] then "#{s[:name]} (#{s[:affiliation]})" else s[:name] end }
    text = Nokogiri::HTML(File.read(compiled_path))
    data[:text] = text.content.gsub(/\n+/,"\n")
    data[:location_name] = [event_attributes[:location][:name]]
    if (event_attributes[:location][:details])
      data[:location_name] << event_attributes[:location][:details]
    end
    data[:location_address] = []
    if (event_attributes[:location][:strasse])
      data[:location_address] << event_attributes[:location][:strasse]
    end
    if (event_attributes[:location][:ort])
      if (event_attributes[:location][:plz])
        data[:location_address] << "#{event_attributes[:location][:plz]} #{event_attributes[:location][:ort]}"
      else
        data[:location_address] << event_attributes[:location][:ort]
      end
    end
    data[:location_geo] = if (event_attributes[:location][:lon])
                     "N #{event_attributes[:location][:lon]} E #{event_attributes[:location][:lat]}"
                   else
                     ""
                   end
    data[:abstract] = text.text
    calendar_items = site.items.select do |i|
      (i.attributes[:kind]=='event') && (i.attributes[:startdate].to_datetime>event_attributes[:startdate].to_datetime) && !i.identifier.to_s.start_with?('/_data/stammtisch/')
    end.sort { |a,b| a.attributes[:startdate].to_datetime <=> b.attributes[:startdate].to_datetime }
    data[:calendar] = calendar_items[0..5].map do |i|
      if i.attributes[:startdate].instance_of?(Date)
        "#{i.attributes[:startdate].strftime("%d.%m.%Y")}: #{i.attributes[:title]}"
      else
        "#{i.attributes[:startdate].strftime("%d.%m.%Y, %H:%M")}h: #{i.attributes[:title]}"
      end
    end
    # Generate qr code
    vevent = []
    vevent << "BEGIN:VEVENT"
    vevent << "SUMMARY:#{event_attributes[:title]}"
    vevent << "DTSTART:#{event_attributes[:startdate].getutc.strftime("%Y%m%dT%H%M%SZ")}"
    vevent << "DTEND:#{event_attributes[:enddate].getutc.strftime("%Y%m%dT%H%M%SZ")}"
    vevent << "LOCATION:#{data[:location_name].join(", ")}"
    vevent << "DESCRIPTION:Weitere Infos: #{site.config[:base_url]}#{event_path}"
    vevent << "END:VEVENT"
    data[:qr_img] = get_qr(vevent.join("\n")).as_png(module_px_size: 1, border_modules: 0)
    # Filenames
    presse_txt = (outputdir + '_presse.txt').to_s
    aushang_svg = (outputdir + '_aushang.svg').to_s
    flyer_svg = (outputdir + '_flyer.svg').to_s
    aushang_pdf = (outputdir + 'aushang.pdf').to_s
    flyer_pdf = (outputdir + 'flyer.pdf').to_s
    # Write press txt
    if allow_creation(presse_txt)
      process_template(site.items.object_with_identifier('/_data/presse/').content.filename, presse_txt, data)
    end
    # Write svgs
    if allow_creation(aushang_svg)
      process_template(site.items.object_with_identifier('/_data/aushang/').content.filename, aushang_svg, data)
    end
    if allow_creation(flyer_svg)
      process_template(site.items.object_with_identifier('/_data/flyer/').content.filename, flyer_svg, data)
    end
    # Create pdfs
    if allow_creation(aushang_pdf)
      svg_to_pdf(aushang_svg, aushang_pdf)
    end
    if allow_creation(flyer_pdf)
      svg_to_pdf(flyer_svg, flyer_pdf)
    end
  end
end

runner CreateFlyer

