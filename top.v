// ============================================================================
// Módulo: top (ARQUITECTURA PROFESIONAL CON ANTIMECÁNICO Y ANULACIÓN MANUAL)
// Descripción: Controla el reloj simulado, el bus I2C y añade un botón de
//              dispensación manual prioritario con filtro de rebotes interno.
// ============================================================================
module top(
    input wire clk,              // 50 MHz
    input wire rst_n,            // Reset Activo Bajo
    input wire btn1,             // Botón de Dispensado Manual (Activo Bajo)

    output wire gpio1,           // Servo Control PWM
    output wire gpio2,           // SCL hacia el LCD (Open-Drain)
    output wire gpio3            // SDA hacia el LCD (Open-Drain)
);

    wire sys_rst;
    assign sys_rst = ~rst_n;

    // ------------------------------------------------------------------------
    // SEÑAL DE RELOJ REAL DE 1 SEGUNDO
    // ------------------------------------------------------------------------
    wire tick_1s;
    clock_enable clk_en_u (.clk(clk), .rst(sys_rst), .tick_1s(tick_1s));

    // ------------------------------------------------------------------------
    // INTERCONEXIÓN DEL RELOJ SIMULADO ORIGINAL (1 HORA = 30 TICKS REALES)
    // ------------------------------------------------------------------------
    wire [4:0] sim_seconds; 
    wire [4:0] sim_hours;
    reg [19:0] current_pulse_width;

    simulated_clock sim_clock_u(
        .clk(clk), 
        .rst(sys_rst), 
        .tick_1s(tick_1s), 
        .seconds(sim_seconds), 
        .hours(sim_hours)
    );

    wire es_hora_comida;
    assign es_hora_comida = (sim_hours == 5'd7 || sim_hours == 5'd14 || sim_hours == 5'd20);

    // ------------------------------------------------------------------------
    // FILTRO ANTIRREBOTE (DEBOUNCER) INTEGRADO PARA EL BOTÓN MANUAL
    // ------------------------------------------------------------------------
    reg [19:0] btn_count;
    reg        btn_stable;

    always @(posedge clk or posedge sys_rst) begin
        if (sys_rst) begin
            btn_count  <= 0;
            btn_stable <= 1'b1; // Abierto por defecto (Pull-up interno/externo)
        end else begin
            if (btn1 == btn_stable) begin
                btn_count <= 0; // Si el estado no ha cambiado, el contador se limpia
            end else begin
                btn_count <= btn_count + 1'b1;
                if (btn_count == 20'd1_000_000) begin // 20ms de estabilidad a 50MHz
                    btn_stable <= btn1;
                    btn_count  <= 0;
                end
            end
        end
    end

    // Detectamos si el botón está presionado (asumiendo hardware Activo Bajo: 0 = Hundido)
    wire manual_activo;
    assign manual_activo = (btn_stable == 1'b0); 

    // ------------------------------------------------------------------------
    // CONTROL ATÓMICO UNIFICADO (MANUAL + AUTOMÁTICO)
    // ------------------------------------------------------------------------
    reg [1:0] selector_pantalla;

    always @(*) begin
        if (manual_activo) begin
            // El botón manual tiene la máxima prioridad sobre el reloj simulado
            selector_pantalla   = 2'd2;         // Fuerza la pantalla "DISPENSANDO"
            current_pulse_width = 20'd100_000;  // Abre el servo (180 grados)
        end else if (es_hora_comida) begin
            // Si nadie oprime el botón, corre el ciclo automatizado normal
            if (sim_seconds >= 5'd0 && sim_seconds <= 5'd2) begin
                selector_pantalla   = 2'd1;         // Alerta (3 Segundos)
                current_pulse_width = 20'd100_000;  // Abre simultáneamente
            end else if (sim_seconds >= 5'd3 && sim_seconds <= 5'd9) begin
                selector_pantalla   = 2'd2;         // Dispensando (7 Segundos)
                current_pulse_width = 20'd100_000;  // Mantiene abierto
            end else if (sim_seconds >= 5'd10 && sim_seconds <= 5'd13) begin
                selector_pantalla   = 2'd3;         // Cierre / Disp. Completado (4 Segundos)
                current_pulse_width = 20'd50_000;   // Cierra inmediatamente
            end else begin
                selector_pantalla   = 2'd0;         // Espera el resto de la hora
                current_pulse_width = 20'd50_000;   // Cerrado
            end
        end else begin
            selector_pantalla   = 2'd0;             // Estado de reposo normal del día
            current_pulse_width = 20'd50_000;       // Cerrado
        end
    end
    
    servo_pwm servo_u(.clk(clk), .rst(sys_rst), .pulse_width(current_pulse_width), .pwm_out(gpio1));

    // ------------------------------------------------------------------------
    // GENERADOR DE TICK BUS I2C (100 kHz SCL)
    // ------------------------------------------------------------------------
    reg [7:0] i2c_clk_div;
    reg       i2c_tick;

    always @(posedge clk or posedge sys_rst) begin
        if (sys_rst) begin
            i2c_clk_div <= 0;
            i2c_tick    <= 1'b0;
        end else begin
            if (i2c_clk_div >= 8'd124) begin
                i2c_clk_div <= 0;
                i2c_tick    <= 1'b1;
            end else begin
                i2c_clk_div <= i2c_clk_div + 1'b1;
                i2c_tick    <= 1'b0;
            end
        end
    end

    // ------------------------------------------------------------------------
    // CÁLCULO EN CALIENTE DE LA ROM VIRTUAL DINÁMICA
    // ------------------------------------------------------------------------
    reg [7:0] master_index; 
    
    wire       dynamic_line_sel = (master_index >= 8'd90);
    wire [3:0] dynamic_char_idx = dynamic_line_sel ? (master_index - 8'd94) >> 2 : (master_index - 8'd26) >> 2;
    wire [1:0] byte_phase       = dynamic_line_sel ? (master_index - 8'd94) & 2'b11 : (master_index - 8'd26) & 2'b11;
    wire [7:0] current_ascii;

    lcd_text_manager text_rom_u(
        .selector_pantalla(selector_pantalla),
        .caracter_idx(dynamic_char_idx),
        .linea_sel(dynamic_line_sel),
        .sim_hours(sim_hours),
        .sim_seconds(sim_seconds),
        .ascii_char(current_ascii)
    );

    reg [7:0] lcd_out_byte;
    reg [7:0] init_rom [0:21];
    
    initial begin
        init_rom[0]=8'h3C; init_rom[1]=8'h38; init_rom[2]=8'h3C; init_rom[3]=8'h38; 
        init_rom[4]=8'h2C; init_rom[5]=8'h28;
        init_rom[6]=8'h2C; init_rom[7]=8'h28; init_rom[8]=8'h8C; init_rom[9]=8'h88;
        init_rom[10]=8'h0C; init_rom[11]=8'h08; init_rom[12]=8'hFC; init_rom[13]=8'hF8;
        init_rom[14]=8'h0C; init_rom[15]=8'h08; init_rom[16]=8'h1C; init_rom[17]=8'h18;
        init_rom[18]=8'h0C; init_rom[19]=8'h08; init_rom[20]=8'h6C; init_rom[21]=8'h68;
    end

    always @(*) begin
        if (master_index <= 8'd21) begin
            lcd_out_byte = init_rom[master_index];
        end else if (master_index >= 8'd22 && master_index <= 8'd25) begin
            case (master_index - 8'd22)
                2'd0: lcd_out_byte = 8'h8C; 2'd1: lcd_out_byte = 8'h88;
                2'd2: lcd_out_byte = 8'h0C; 2'd3: lcd_out_byte = 8'h08;
            endcase
        end else if (master_index >= 8'd26 && master_index <= 8'd89) begin
            case (byte_phase)
                2'd0: lcd_out_byte = {current_ascii[7:4], 4'hD}; 
                2'd1: lcd_out_byte = {current_ascii[7:4], 4'h9}; 
                2'd2: lcd_out_byte = {current_ascii[3:0], 4'hD}; 
                2'd3: lcd_out_byte = {current_ascii[3:0], 4'h9}; 
            endcase
        end else if (master_index >= 8'd90 && master_index <= 8'd93) begin
            case (master_index - 8'd90)
                2'd0: lcd_out_byte = 8'hCC; 2'd1: lcd_out_byte = 8'hC8;
                2'd2: lcd_out_byte = 8'h0C; 2'd3: lcd_out_byte = 8'h08;
            endcase
        end else begin
            case (byte_phase)
                2'd0: lcd_out_byte = {current_ascii[7:4], 4'hD};
                2'd1: lcd_out_byte = {current_ascii[7:4], 4'h9};
                2'd2: lcd_out_byte = {current_ascii[3:0], 4'hD};
                2'd3: lcd_out_byte = {current_ascii[3:0], 4'h9};
            endcase
        end
    end

    // Detector de refresco masivo síncrono
    reg        refresh_trigger;
    reg [4:0]  prev_seconds;
    reg [1:0]  prev_screen;
    
    always @(posedge clk or posedge sys_rst) begin
        if (sys_rst) begin
            refresh_trigger <= 1'b0;
            prev_seconds    <= 5'd0;
            prev_screen     <= 2'b0;
        end else begin
            prev_seconds <= sim_seconds;
            prev_screen  <= selector_pantalla;
            if ((sim_seconds != prev_seconds) || (selector_pantalla != prev_screen)) begin
                refresh_trigger <= 1'b1;
            end else if (state == ST_START) begin
                refresh_trigger <= 1'b0;
            end
        end
    end

    // ------------------------------------------------------------------------
    // FSM I2C ESTÁNDAR DE TRANSMISIÓN
    // ------------------------------------------------------------------------
    localparam ST_IDLE       = 3'd0;
    localparam ST_START      = 3'd1;
    localparam ST_DATA       = 3'd2;
    localparam ST_ACK        = 3'd3;
    localparam ST_STOP       = 3'd4;
    localparam Gram_DELAY   = 3'd5;

    reg [2:0]  state;
    reg [1:0]  phase;
    reg [3:0]  bit_cnt;
    reg        mode; 
    reg [20:0] delay_counter;

    reg        scl_out;
    reg        sda_out;
    reg [7:0]  tx_buffer;

    assign gpio2 = (scl_out == 1'b0) ? 1'b0 : 1'bz;
    assign gpio3 = (sda_out == 1'b0) ? 1'b0 : 1'bz;

    always @(posedge clk or posedge sys_rst) begin
        if (sys_rst) begin
            state         <= ST_START; 
            phase         <= 0;
            bit_cnt       <= 0;
            master_index  <= 0;
            mode          <= 0;
            delay_counter <= 0;
            scl_out       <= 1;
            sda_out       <= 1;
        end else if (i2c_tick) begin
            case (state)

                ST_IDLE: begin
                    scl_out <= 1; sda_out <= 1;
                    if (refresh_trigger) begin
                        master_index <= 8'd22; 
                        mode         <= 0;
                        state        <= ST_START;
                    end
                end

                ST_START: begin
                    case (phase)
                        2'd0: begin sda_out <= 0; phase <= 2'd1; end
                        2'd1: begin scl_out <= 0; phase <= 2'd2; end
                        2'd2: begin
                            phase     <= 2'd0;
                            bit_cnt   <= 0;
                            tx_buffer <= (mode == 0) ? 8'h4E : lcd_out_byte;
                            state     <= ST_DATA;
                        end
                    endcase
                end

                ST_DATA: begin
                    case (phase)
                        2'd0: begin scl_out <= 0; sda_out <= tx_buffer[7 - bit_cnt]; phase <= 2'd1; end
                        2'd1: begin scl_out <= 1; phase <= 2'd2; end
                        2'd2: begin scl_out <= 0; phase <= 2'd3; end
                        2'd3: begin
                            phase <= 2'd0;
                            if (bit_cnt < 4'd7) begin
                                bit_cnt <= bit_cnt + 1'b1;
                            end else begin
                                bit_cnt <= 0;
                                state   <= ST_ACK;
                            end
                        end
                    endcase
                end

                ST_ACK: begin
                    case (phase)
                        2'd0: begin scl_out <= 0; sda_out <= 1; phase <= 2'd1; end
                        2'd1: begin scl_out <= 1; phase <= 2'd2; end
                        2'd2: begin scl_out <= 0; phase <= 2'd3; end
                        2'd3: begin
                            phase <= 2'd0;
                            if (mode == 0) begin
                                mode      <= 1;
                                tx_buffer <= lcd_out_byte;
                                state     <= ST_DATA;
                            end else begin
                                state <= ST_STOP;
                            end
                        end
                    endcase
                end

                ST_STOP: begin
                    case (phase)
                        2'd0: begin scl_out <= 0; sda_out <= 0; phase <= 2'd1; end
                        2'd1: begin scl_out <= 1; phase <= 2'd2; end
                        2'd2: begin sda_out <= 1; phase <= 2'd3; end
                        2'd3: begin
                            phase <= 2'd0;
                            mode  <= 0;
                            if (master_index == 8'd17) begin
                                master_index <= master_index + 1'b1;
                                state        <= Gram_DELAY; 
                            end else if (master_index < 8'd157) begin
                                master_index <= master_index + 1'b1;
                                state        <= ST_START;
                            end else begin
                                state <= ST_IDLE; 
                            end
                        end
                    endcase
                end

                Gram_DELAY: begin
                    if (delay_counter < 21'd800) begin
                        delay_counter <= delay_counter + 1'b1;
                    end else begin
                        delay_counter <= 0;
                        state         <= ST_START;
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule