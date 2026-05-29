// ============================================================================
// Módulo: lcd_text_manager (INTERFAZ DINÁMICA DE PRODUCCIÓN REFINADA)
// Descripción: Mapea los caracteres ASCII agregando 'h' al reloj simulado,
//              etiqueta "PROX. DISP:" y estado "DISP. COMPLETADO".
// ============================================================================
module lcd_text_manager(
    input wire [1:0] selector_pantalla, // 0: Espera, 1: Alerta, 2: Dispensando, 3: Cierre
    input wire [3:0] caracter_idx,      // Posición del carácter (0 a 15)
    input wire linea_sel,               // 0: Línea arriba, 1: Línea abajo
    input wire [4:0] sim_hours,         // Horas actuales del sistema (0 a 23)
    input wire [4:0] sim_seconds,       // Ticks/Segundos nativos del sistema (0 a 29)
    output reg [7:0] ascii_char         // Carácter ASCII de salida hacia el LCD
);

    // Multiplicamos por 2 para que en 30 segundos reales se muestren 60 minutos sim
    wire [5:0] display_minutes;
    assign display_minutes = sim_seconds << 1; 

    // ------------------------------------------------------------------------
    // DESCOMPOSICIÓN DECIMAL PURA
    // ------------------------------------------------------------------------
    reg [7:0] hr_tens, hr_ones;
    reg [7:0] sec_tens, sec_ones;

    always @(*) begin
        // Horas simuladas (00 a 23)
        if (sim_hours < 5'd10) begin
            hr_tens = "0"; hr_ones = "0" + sim_hours;
        end else if (sim_hours < 5'd20) begin
            hr_tens = "1"; hr_ones = "0" + (sim_hours - 5'd10);
        end else begin
            hr_tens = "2"; hr_ones = "0" + (sim_hours - 5'd20);
        end

        // Minutos simulados escalados (00 a 58)
        if (display_minutes < 6'd10) begin
            sec_tens = "0"; sec_ones = "0" + display_minutes;
        end else if (display_minutes < 6'd20) begin
            sec_tens = "1"; sec_ones = "0" + (display_minutes - 6'd10);
        end else if (display_minutes < 6'd30) begin
            sec_tens = "2"; sec_ones = "0" + (display_minutes - 6'd20);
        end else if (display_minutes < 6'd40) begin
            sec_tens = "3"; sec_ones = "0" + (display_minutes - 6'd30);
        end else if (display_minutes < 6'd50) begin
            sec_tens = "4"; sec_ones = "0" + (display_minutes - 6'd40);
        end else begin
            sec_tens = "5"; sec_ones = "0" + (display_minutes - 6'd50);
        end
    end

    // ------------------------------------------------------------------------
    // CÁLCULO LÓGICO DE LA PRÓXIMA DISPENSACIÓN
    // ------------------------------------------------------------------------
    reg [7:0] dose_tens, dose_ones;

    always @(*) begin
        if (sim_hours < 5'd7) begin
            dose_tens = "0"; dose_ones = "7";
        end else if (sim_hours < 5'd14) begin
            dose_tens = "1"; dose_ones = "4";
        end else if (sim_hours < 5'd20) begin
            dose_tens = "2"; dose_ones = "0";
        end else begin
            dose_tens = "0"; dose_ones = "7";
        end
    end

    // ------------------------------------------------------------------------
    // INTERFAZ GRÁFICA DE USUARIO (MAPPING LCD 16X2)
    // ------------------------------------------------------------------------
    always @(*) begin
        case (selector_pantalla)
            
            // PANTALLA 0: REPOSO ACTIVO (Reloj + Próxima Dispensación)
            2'd0: begin
                if (!linea_sel) begin // Línea 1: "HORA SIM. XX:YYh"
                    case (caracter_idx)
                        4'd0 : ascii_char = "H"; 4'd1 : ascii_char = "O"; 4'd2 : ascii_char = "R"; 4'd3 : ascii_char = "A";
                        4'd4 : ascii_char = " "; 4'd5 : ascii_char = "S"; 4'd6 : ascii_char = "I"; 4'd7 : ascii_char = "M";
                        4'd8 : ascii_char = "."; 4'd9 : ascii_char = " "; 4'd10: ascii_char = hr_tens; 4'd11: ascii_char = hr_ones;
                        4'd12: ascii_char = ":"; 4'd13: ascii_char = sec_tens; 4'd14: ascii_char = sec_ones; 4'd15: ascii_char = "h";
                    endcase
                end else begin        // Línea 2: "PROX. DISP: ZZh "
                    case (caracter_idx)
                        4'd0 : ascii_char = "P"; 4'd1 : ascii_char = "R"; 4'd2 : ascii_char = "O"; 4'd3 : ascii_char = "X";
                        4'd4 : ascii_char = "."; 4'd5 : ascii_char = " "; 4'd6 : ascii_char = "D"; 4'd7 : ascii_char = "I";
                        4'd8 : ascii_char = "S"; 4'd9 : ascii_char = "P"; 4'd10: ascii_char = ":"; 4'd11: ascii_char = " ";
                        4'd12: ascii_char = dose_tens; 4'd13: ascii_char = dose_ones; 4'd14: ascii_char = "h"; 4'd15: ascii_char = " ";
                    endcase
                end
            end

            // PANTALLA 1: ALERTA DE APERTURA (3 SEGUNDOS)
            2'd1: begin
                if (!linea_sel) begin
                    case (caracter_idx)
                        4'd0 : ascii_char = "H"; 4'd1 : ascii_char = "O"; 4'd2 : ascii_char = "R"; 4'd3 : ascii_char = "A";
                        4'd4 : ascii_char = " "; 4'd5 : ascii_char = "D"; 4'd6 : ascii_char = "E"; 4'd7 : ascii_char = " ";
                        4'd8 : ascii_char = "C"; 4'd9 : ascii_char = "O"; 4'd10: ascii_char = "M"; 4'd11: ascii_char = "E";
                        4'd12: ascii_char = "R"; 4'd13: ascii_char = "!"; 4'd14: ascii_char = " "; 4'd15: ascii_char = " ";
                    endcase
                end else begin
                    case (caracter_idx)
                        4'd0 : ascii_char = "A"; 4'd1 : ascii_char = "b"; 4'd2 : ascii_char = "r"; 4'd3 : ascii_char = "i";
                        4'd4 : ascii_char = "e"; 4'd5 : ascii_char = "n"; 4'd6 : ascii_char = "d"; 4'd7 : ascii_char = "o";
                        4'd8 : ascii_char = "."; 4'd9 : ascii_char = "."; 4'd10: ascii_char = "."; 4'd11: ascii_char = " ";
                        4'd12: ascii_char = ">"; 4'd13: ascii_char = ">"; 4'd14: ascii_char = ">"; 4'd15: ascii_char = " ";
                    endcase
                end
            end

            // PANTALLA 2: MOTOR ACTIVO / DISPENSANDO (7 SEGUNDOS)
            2'd2: begin
                if (!linea_sel) begin
                    case (caracter_idx)
                        4'd0 : ascii_char = " "; 4'd1 : ascii_char = " "; 4'd2 : ascii_char = "D"; 4'd3 : ascii_char = "I";
                        4'd4 : ascii_char = "S"; 4'd5 : ascii_char = "P"; 4'd6 : ascii_char = "E"; 4'd7 : ascii_char = "N";
                        4'd8 : ascii_char = "S"; 4'd9 : ascii_char = "A"; 4'd10: ascii_char = "N"; 4'd11: ascii_char = "D";
                        4'd12: ascii_char = "O"; 4'd13: ascii_char = " "; 4'd14: ascii_char = " "; 4'd15: ascii_char = " ";
                    endcase
                end else begin
                    case (caracter_idx)
                        4'd0 : ascii_char = " "; 4'd1 : ascii_char = " "; 4'd2 : ascii_char = " "; 4'd3 : ascii_char = "P";
                        4'd4 : ascii_char = "R"; 4'd5 : ascii_char = "O"; 4'd6 : ascii_char = "C"; 4'd7 : ascii_char = "E";
                        4'd8 : ascii_char = "S"; 4'd9 : ascii_char = "A"; 4'd10: ascii_char = "N"; 4'd11: ascii_char = "D";
                        4'd12: ascii_char = "O"; 4'd13: ascii_char = " "; 4'd14: ascii_char = " "; 4'd15: ascii_char = " ";
                    endcase
                end
            end

            // PANTALLA 3: CONFIRMACIÓN DE CIERRE (4 SEGUNDOS - "DISP. COMPLETADO")
            2'd3: begin
                if (!linea_sel) begin
                    case (caracter_idx)
                        4'd0 : ascii_char = "D"; 4'd1 : ascii_char = "I"; 4'd2 : ascii_char = "S"; 4'd3 : ascii_char = "P";
                        4'd4 : ascii_char = "."; 4'd5 : ascii_char = " "; 4'd6 : ascii_char = "C"; 4'd7 : ascii_char = "O";
                        4'd8 : ascii_char = "M"; 4'd9 : ascii_char = "P"; 4'd10: ascii_char = "L"; 4'd11: ascii_char = "E";
                        4'd12: ascii_char = "T"; 4'd13: ascii_char = "A"; 4'd14: ascii_char = "D"; 4'd15: ascii_char = "O";
                    endcase
                end else begin
                    case (caracter_idx)
                        4'd0 : ascii_char = "C"; 4'd1 : ascii_char = "e"; 4'd2 : ascii_char = "r"; 4'd3 : ascii_char = "r";
                        4'd4 : ascii_char = "a"; 4'd5 : ascii_char = "n"; 4'd6 : ascii_char = "d"; 4'd7 : ascii_char = "o";
                        4'd8 : ascii_char = "."; 4'd9 : ascii_char = "."; 4'd10: ascii_char = "."; 4'd11: ascii_char = " ";
                        4'd12: ascii_char = "<"; 4'd13: ascii_char = "<"; 4'd14: ascii_char = "<"; 4'd15: ascii_char = " ";
                    endcase
                end
            end
            default: ascii_char = " ";
        endcase
    end

endmodule