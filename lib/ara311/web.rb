# frozen_string_literal: true

require "json"
require "socket"

module Ara311
  # Interface web local do ARA 311.
  # Somente biblioteca padrão do Ruby: nenhum gem, nenhum build.
  module Web
    PAGE = <<~HTML
      <!doctype html>
      <html lang="pt-BR">
      <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>ARA 311 · Matemática Financeira</title>
      <style>
        :root{--bg:#06130d;--card:#0e241a;--line:#1f4d36;--text:#f2fff7;--muted:#a9d6bd;
              --green:#22c55e;--mint:#4ade80;--gold:#f5c542;--dark:#052e16}
        *{box-sizing:border-box} body{margin:0;font-family:Inter,system-ui,sans-serif;color:var(--text);
          background:radial-gradient(900px 500px at 15% -10%,#15803d55,transparent),
                     radial-gradient(800px 500px at 90% 0,#f5c54233,transparent),var(--bg)}
        main{max-width:920px;margin:0 auto;padding:48px 20px 72px}
        .logo{width:76px;height:76px;border-radius:22px;display:grid;place-items:center;font-size:40px;font-weight:900;
          color:#052e16;background:linear-gradient(135deg,var(--mint),var(--gold));box-shadow:0 18px 50px #22c55e44}
        h1{font-size:clamp(42px,7vw,72px);margin:18px 0 4px;letter-spacing:-.04em}
        h1 span{background:linear-gradient(90deg,var(--mint),var(--gold));-webkit-background-clip:text;color:transparent}
        .sub{color:var(--muted);font-size:19px;margin:0 0 30px}
        .card{background:#0e241acc;border:1px solid var(--line);border-radius:24px;padding:22px;
          box-shadow:0 24px 70px #0008}
        form{display:flex;gap:12px} input{flex:1;background:#081a11;color:var(--text);border:1px solid var(--line);
          border-radius:16px;padding:17px 18px;font-size:18px;outline:none;min-width:0}
        input:focus{border-color:var(--green)}
        button{border:0;border-radius:16px;padding:0 26px;font-size:17px;font-weight:700;cursor:pointer;
          color:#052e16;background:linear-gradient(90deg,var(--mint),var(--gold))}
        .chips{display:flex;flex-wrap:wrap;gap:9px;margin:18px 0 0}
        .chip{background:#ffffff10;border:1px solid var(--line);color:var(--muted);border-radius:999px;
          padding:8px 13px;font-size:14px;cursor:pointer}
        .chip:hover{color:var(--text);border-color:var(--green)}
        #result{margin-top:20px;display:none}
        .op{color:var(--mint);font-weight:800;text-transform:uppercase;letter-spacing:.12em;font-size:13px}
        .answer{font-size:clamp(24px,4vw,38px);font-weight:800;margin:8px 0;word-break:break-word;white-space:pre-wrap}
        ol{color:var(--muted);line-height:1.75}
        code{background:#081a11;border:1px solid var(--line);border-radius:10px;padding:4px 8px;color:#ffe9a8}
        footer{color:#7fb894;margin-top:28px;text-align:center}
      </style>
      </head>
      <body><main>
        <div class="logo">$</div>
        <h1>ARA <span>311</span></h1>
        <p class="sub">Um agente com uma função específica: matemática financeira em Ruby, passo a passo.</p>
        <section class="card">
          <form id="form"><input id="prompt" autocomplete="off"
            placeholder="Ex.: montante de 1000 a 1% ao mês por 12 meses"
            value="montante de 1000 a 1% ao mês por 12 meses">
            <button>Resolver</button></form>
          <div class="chips" id="chips"></div>
          <div id="result"><div class="op" id="op"></div><div class="answer" id="answer"></div>
            <ol id="steps"></ol><p>LaTeX: <code id="latex"></code></p></div>
        </section>
        <footer>ARA 311 · projeto de allyxzs</footer>
      </main>
      <script>
      const examples=["montante de 1000 a 1% ao mês por 12 meses",
       "parcela de 10000 em 12 vezes a 2% ao mês",
       "valor futuro com aporte mensal de 500 a 0,8% ao mês por 24 meses",
       "VPL com taxa de 10% e fluxo -1000, 300, 400, 500",
       "TIR do fluxo -1000, 300, 400, 500",
       "tabela SAC de 12000 em 12 vezes a 1% ao mês",
       "taxa nominal de 12% ao ano com capitalização mensal"];
      const chips=document.querySelector("#chips"), input=document.querySelector("#prompt");
      examples.forEach(text=>{const b=document.createElement("button");b.className="chip";b.textContent=text;
       b.onclick=()=>{input.value=text;document.querySelector("#form").requestSubmit()};chips.append(b)});
      document.querySelector("#form").addEventListener("submit",async event=>{
       event.preventDefault();
       const response=await fetch("/api/solve",{method:"POST",headers:{"Content-Type":"application/json"},
         body:JSON.stringify({prompt:input.value})});
       const data=await response.json();
       document.querySelector("#result").style.display="block";
       document.querySelector("#op").textContent=data.operation||"Erro";
       document.querySelector("#answer").textContent=data.result||data.error;
       document.querySelector("#steps").innerHTML=(data.steps||[]).map(s=>`<li>${s}</li>`).join("");
       document.querySelector("#latex").textContent=data.latex||"";
      });
      document.querySelector("#form").requestSubmit();
      </script></body></html>
    HTML

    module_function

    def serve(host: "127.0.0.1", port: 3110, out: $stdout)
      server = TCPServer.new(host, port)
      out.puts "ARA 311 no ar: http://#{host}:#{port}  (Ctrl+C para parar)"
      agent = Agent.new
      loop do
        client = server.accept
        Thread.new(client) { |socket| handle(socket, agent) }
      end
    rescue Interrupt
      out.puts "\nARA 311 encerrado."
    end

    def handle(socket, agent)
      request_line = socket.gets
      return close(socket) unless request_line

      method, path = request_line.split
      headers = {}
      while (line = socket.gets) && line != "\r\n"
        key, value = line.split(":", 2)
        headers[key.downcase.strip] = value.strip
      end
      body = headers["content-length"] ? socket.read(headers["content-length"].to_i) : ""

      status, type, payload =
        if method == "GET" && ["/", "/index.html"].include?(path)
          [200, "text/html; charset=utf-8", PAGE]
        elsif method == "POST" && path == "/api/solve"
          begin
            prompt = JSON.parse(body).fetch("prompt", "")
            [200, "application/json; charset=utf-8", JSON.generate(agent.solve(prompt).to_h)]
          rescue StandardError => e
            [400, "application/json; charset=utf-8", JSON.generate({ error: e.message })]
          end
        else
          [404, "text/plain; charset=utf-8", "Não encontrado"]
        end

      socket.write "HTTP/1.1 #{status} OK\r\nContent-Type: #{type}\r\n" \
                   "Content-Length: #{payload.bytesize}\r\nConnection: close\r\n\r\n#{payload}"
      close(socket)
    end

    def close(socket)
      socket.close
    rescue IOError
      nil
    end
  end
end
