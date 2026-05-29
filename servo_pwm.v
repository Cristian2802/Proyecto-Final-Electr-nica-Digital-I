module servo_pwm(

    input wire clk,                 // Clock 50 MHz
    input wire rst,                 // Reset
    input wire [19:0] pulse_width, // Duración HIGH
    output reg pwm_out             // Señal PWM

);

    // ==========================================
    // CONTADOR PRINCIPAL
    // ==========================================

    reg [19:0] counter;

    // ==========================================
    // PERIODO PWM = 20 ms
    // 50 MHz -> 1,000,000 ciclos
    // ==========================================

    parameter PERIOD = 20'd1_000_000;

    // ==========================================
    // PWM
    // ==========================================

    always @(posedge clk or posedge rst)
    begin

        // RESET
        if(rst)
        begin
            counter <= 0;
            pwm_out <= 0;
        end

        else
        begin

            // CONTADOR
            if(counter < PERIOD - 1)
                counter <= counter + 1;
            else
                counter <= 0;

            // PWM
            if(counter < pulse_width)
                pwm_out <= 1;
            else
                pwm_out <= 0;

        end
    end

endmodule