require 'msf/core'

class MetasploitModule < Msf::Auxiliary
  include Msf::Auxiliary::Scanner
  include Msf::Auxiliary::Report

  def initialize
    super(
      'Name'           => 'Custom Raw TCP Protocol Test for Development Ports',
      'Description'    => %q{
        Tests raw TCP connections on ports 3000, 8000, 8080 with various
        protocols and payloads to identify service behavior when standard
        HTTP/HTTPS requests timeout or reset.
      },
      'Author'         => ['Security Researcher'],
      'License'        => MSF_LICENSE,
      'References'     => []
    )

    register_options([
      Opt::RPORT(3000),
      OptString.new('PROTOCOL', [true, 'Protocol to test', 'HTTP']),
      OptString.new('PAYLOAD', [false, 'Custom payload to send', '']),
      OptInt.new('TIMEOUT', [true, 'Connection timeout', 3])
    ])
  end

  def run_host(ip)
    port = datastore['RPORT']
    protocol = datastore['PROTOCOL']
    timeout = datastore['TIMEOUT']
    
    print_status("Testing #{ip}:#{port} with protocol: #{protocol}")
    
    begin
      sock = Rex::Socket::Tcp.create(
        'PeerHost' => ip,
        'PeerPort' => port,
        'Timeout'  => timeout
      )
      
      if sock.nil?
        print_error("Failed to connect to #{ip}:#{port}")
        return
      end
      
      print_good("TCP connection established to #{ip}:#{port}")
      
      case protocol.upcase
      when 'HTTP'
        test_http(sock, ip, port)
      when 'HTTPS'
        test_https(sock, ip, port)
      when 'WEBSOCKET'
        test_websocket(sock, ip, port)
      when 'RAW'
        test_raw(sock, ip, port)
      when 'PROXY'
        test_proxy(sock, ip, port)
      else
        test_custom(sock, ip, port, datastore['PAYLOAD'])
      end
      
      sock.close
      
    rescue ::Exception => e
      print_error("Error testing #{ip}:#{port}: #{e.class} #{e.message}")
    end
  end

  def test_http(sock, ip, port)
    payloads = [
      "GET / HTTP/1.0\r\nHost: #{ip}:#{port}\r\n\r\n",
      "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nConnection: close\r\n\r\n",
      "GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\nUser-Agent: Mozilla/5.0\r\nAccept: */*\r\nConnection: keep-alive\r\n\r\n",
      "HEAD / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n",
      "OPTIONS / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n",
      "PROPFIND / HTTP/1.1\r\nHost: cbridge.celer.network\r\nDepth: 0\r\n\r\n"
    ]
    
    payloads.each_with_index do |payload, idx|
      begin
        print_status("Sending HTTP payload #{idx + 1}/#{payloads.length}")
        sock.put(payload)
        
        begin
          response = sock.get_once(-1, timeout)
          if response
            print_good("Received response (#{response.length} bytes):")
            print_line(response[0..500])
            report_service(
              :host => ip,
              :port => port,
              :proto => 'tcp',
              :name => 'http',
              :info => "Responded to HTTP payload #{idx + 1}"
            )
          else
            print_warning("No response to HTTP payload #{idx + 1}")
          end
        rescue ::Timeout::Error
          print_warning("Timeout waiting for response to HTTP payload #{idx + 1}")
        end
        
        sleep(0.5)
      rescue => e
        print_error("Error with HTTP payload #{idx + 1}: #{e.message}")
      end
    end
  end

  def test_https(sock, ip, port)
    print_status("Attempting TLS handshake...")
    begin
      ctx = OpenSSL::SSL::SSLContext.new
      ctx.verify_mode = OpenSSL::SSL::VERIFY_NONE
      ssl = OpenSSL::SSL::SSLSocket.new(sock, ctx)
      ssl.sync_close = true
      ssl.connect
      
      print_good("TLS handshake successful")
      
      ssl.put("GET / HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n")
      response = ssl.gets
      
      if response
        print_good("HTTPS response received")
        print_line(response)
      end
      
      ssl.close
    rescue => e
      print_error("HTTPS test failed: #{e.message}")
    end
  end

  def test_websocket(sock, ip, port)
    key = Rex::Text.rand_text_alphanumeric(16)
    payload = "GET / HTTP/1.1\r\n"
    payload << "Host: cbridge.celer.network\r\n"
    payload << "Upgrade: websocket\r\n"
    payload << "Connection: Upgrade\r\n"
    payload << "Sec-WebSocket-Key: #{Rex::Text.encode_base64(key)}\r\n"
    payload << "Sec-WebSocket-Version: 13\r\n"
    payload << "\r\n"
    
    print_status("Sending WebSocket handshake...")
    sock.put(payload)
    
    begin
      response = sock.get_once(-1, 3)
      if response
        print_good("WebSocket handshake response:")
        print_line(response)
      end
    rescue => e
      print_error("WebSocket test failed: #{e.message}")
    end
  end

  def test_proxy(sock, ip, port)
    payloads = [
      "CONNECT cbridge.celer.network:443 HTTP/1.1\r\nHost: cbridge.celer.network:443\r\n\r\n",
      "GET http://cbridge.celer.network/ HTTP/1.1\r\nHost: cbridge.celer.network\r\n\r\n"
    ]
    
    payloads.each_with_index do |payload, idx|
      print_status("Testing proxy method #{idx + 1}")
      sock.put(payload)
      
      begin
        response = sock.get_once(-1, 3)
        if response
          print_good("Proxy response received:")
          print_line(response[0..500])
        end
      rescue => e
        print_warning("No proxy response: #{e.message}")
      end
    end
  end

  def test_raw(sock, ip, port)
    payloads = [
      "\x00\x01\x02\x03",
      "HELLO\r\n",
      "PING\r\n",
      "STATUS\r\n"
    ]
    
    payloads.each do |payload|
      print_status("Sending raw payload: #{payload.inspect}")
      sock.put(payload)
      
      begin
        response = sock.get_once(-1, 2)
        if response
          print_good("Raw response: #{response.inspect}")
        end
      rescue => e
        print_warning("No raw response: #{e.message}")
      end
    end
  end

  def test_custom(sock, ip, port, custom_payload)
    if custom_payload.empty?
      print_error("No custom payload provided")
      return
    end
    
    print_status("Sending custom payload...")
    sock.put(custom_payload)
    
    begin
      response = sock.get_once(-1, 3)
      if response
        print_good("Custom payload response:")
        print_line(response)
      end
    rescue => e
      print_error("Custom payload test failed: #{e.message}")
    end
  end
end

