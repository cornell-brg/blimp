//========================================================================
// FSqrt.v
//========================================================================
// Single-precision floating-point divider (FSQRT.S).
//========================================================================
/*
  Follows IEEE standards.
  Takes ~30 cycles
  
*/
`ifndef HW_EXECUTE_EXECUTE_UNITS_L8_FDIV_V
`define HW_EXECUTE_EXECUTE_UNITS_L8_FDIV_V

`include "defs/UArch.v"
`include "intf/D__XIntf.v"
`include "intf/X__WIntf.v"

import UArch::*;

module FSqrt (
  input  logic clk,
  input  logic rst,

  //----------------------------------------------------------------------
  // D <-> X Interface
  //----------------------------------------------------------------------

  D__XIntf.X_intf D,

  //----------------------------------------------------------------------
  // X <-> W Interface
  //----------------------------------------------------------------------

  X__WIntf.X_intf W
);

  localparam p_seq_num_bits   = D.p_seq_num_bits;
  localparam p_phys_addr_bits = D.p_phys_addr_bits;

  //----------------------------------------------------------------------
  // Register inputs
  //----------------------------------------------------------------------

  typedef struct packed {
    logic                        val;
    logic                 [31:0] pc;
    logic   [p_seq_num_bits-1:0] seq_num;
    logic                 [31:0] op1;
    logic                 [31:0] op2;
    logic                  [4:0] waddr;
    rv_uop                       uop;
    logic [p_phys_addr_bits-1:0] preg;
    logic [p_phys_addr_bits-1:0] ppreg;
    logic                        is_fp;
  } D_input;

  D_input D_reg, D_reg_next;
  logic   D_xfer, W_xfer;

  always_ff @( posedge clk ) begin
    if ( rst )
      D_reg <= '0;
    else
      D_reg <= D_reg_next;
  end

  always_comb begin
    D_xfer = D.val & D.rdy;
    W_xfer = W.val & W.rdy;

    if ( D_xfer )
      D_reg_next = '{
        val    : 1'b1,
        pc     : D.pc,
        seq_num: D.seq_num,
        op1    : D.op1,
        op2    : D.op2,
        waddr  : D.waddr,
        uop    : D.uop,
        preg   : D.preg,
        ppreg  : D.ppreg,
        is_fp  : D.is_fp
      };
    else if ( W_xfer )
      D_reg_next = '0;
    else
      D_reg_next = D_reg;
  end

  //----------------------------------------------------------------------
  // Sqrt LOGIC-- PUT ALL UR WORK HERE Lucas!!
  //----------------------------------------------------------------------

typedef enum logic [2:0]{
    IDLE =  3'b000,
    PREP =  3'b001,
    CALC =  3'b010,
    ROUND = 3'b011,
    PACK =  3'b100,
    DONE =  3'b111
  } state_t;

  typedef enum logic [2:0] {
    ZERO =   3'b000,
    DENORM = 3'b001,
    QNAN =   3'b010,
    SNAN =   3'b011,
    NEG =    3'b100,
    NORM =   3'b101,
    INF =    3'b111
  } decode_f_t;
  
  localparam logic [9:0] QNAN_ID = 10'b0_11111111_1;
  localparam logic [31:0] INFINITY = 32'h7F80_0000;
  localparam ROOT_BITS = 26;

  logic [31:0] fnum;
  logic [31:0] result;
  logic signed [9:0] exp;
  logic [24:0] sig;
  logic [4:0] count;
  logic signed [ROOT_BITS+2:0] r, r_new;
  logic [ROOT_BITS-1:0] q, q_new;
  state_t state, next_state;
  logic m_not_zero;
  logic e_not_zero;
  logic e_max;
  logic special_case;
  logic round_up, guard, round_bit, sticky, lsb;
  decode_f_t f_type;

  assign m_not_zero = |fnum[22:0]; 
  assign e_not_zero = |fnum[30:23];
  assign e_max = &fnum[30:23];
  assign special_case = ~(f_type == NORM || f_type == DENORM);
  assign {lsb, guard, round_bit} = q[ROOT_BITS-24:ROOT_BITS-26];
  assign sticky = |r;
  assign round_up = guard && (round_bit || sticky || lsb);

  always_comb begin : float_decoder
    if (fnum[31] && (m_not_zero | e_not_zero)) f_type = NEG; 
    else if (e_max && m_not_zero)
      if (fnum[22]) f_type = QNAN;
      else f_type = SNAN;
      //flags?
    else if (e_max && ~m_not_zero) f_type = INF;
    else if (~e_not_zero && ~m_not_zero) f_type = ZERO; // allows -0 
    else if (~e_not_zero && m_not_zero) f_type = DENORM;
    else f_type = NORM;
  end

  always_comb begin: state_logic
    case (state)
      IDLE: if (D_xfer) next_state = PREP;
            else next_state = IDLE;
      PREP: if (special_case) next_state = DONE;
            else next_state = CALC;
      CALC: if (count < ROOT_BITS[4:0]-1) next_state = CALC;
            else next_state = ROUND;
      ROUND: next_state = PACK;
      PACK: next_state = DONE;
      DONE: if (W_xfer)
              if (D_xfer) next_state = PREP;
              else next_state = IDLE;
            else next_state = DONE;
      default: next_state = IDLE;
    endcase
  end
  
  logic       found;
  logic [4:0] shift;

  always_comb begin : priority_encoder
    shift = 5'd0;
    found = 1'b0;
    for (int i = 23; i > 0; i = i - 1) begin
      if (!found && fnum[i-1'b1]) begin
        shift = 5'd24 - i[4:0]; // used to normalize m 
        found = 1'b1;
      end
    end
  end
  
  always_ff @(posedge clk) begin : main_logic
    case (state)
    IDLE : if (D_xfer) begin
      fnum <= D.op1;
      count <= 5'd0;
      r <= '0;
      q <= '0;
      end
    PREP: begin
      if (fnum[23]) begin // even exponent
        exp <= ($signed({2'b0, fnum[30:23]}) - 10'sd127) >>> 1; // unpack/shift exp (keep sign)
        sig <= {2'b01, fnum[22:0]}; // leading 1
      end
      else if (!fnum[23] && e_not_zero) begin // odd exponent, sub 1 and shift m
        exp <= ($signed({2'b0, fnum[30:23]}) - 10'sd128) >>> 1;
        sig <= {1'b1, fnum[22:0], 1'b0};
      end
      else if (f_type == DENORM) begin
        if (!shift[0]) begin // even, shift by amount
          exp <= $signed(-10'sd126 - {5'sd0, shift}) >>> 1; // unpack/shift exp (keep sign)
          sig <= {2'b0, fnum[22:0]} << shift; // make 1<m<2
        end
        else if (shift[0]) begin  //odd, shift one more to get even exp
          exp <= $signed(-10'sd126 - {5'sd0, shift} - 10'sd1) >>> 1;
          sig <= {2'b0, fnum[22:0]} << (shift+5'd1); // make 2<m<4
        end
      end
      else begin
        exp <= 'x;
        sig <= 'x;
      end
      
      // handle special cases
      case (f_type)
        NEG: result <= 32'h7FC0_0000; // default QNAN
        QNAN: result <= fnum; // preserve qnan
        SNAN: result <= {QNAN_ID, fnum[21:0]}; // snan -> qnan // flags?
        INF: result <= INFINITY;
        ZERO: result <= fnum; // +- 0
        default: result <= 'x; 
      endcase
    end
    CALC: begin // each iteration
      sig <= sig << 2; // so current index is at left side
      r <= r_new; // iterate
      q <= q_new;
      count <= count+5'd1;
    end
    ROUND: begin
      exp <= exp + 10'sd127; // adjust exponent
      sig <= {1'b0, q[ROOT_BITS-1:ROOT_BITS-24]} + {23'd0, round_up};
      
    end
    PACK: begin
      result[   31] <= 1'b0; // always positive
      result[30:23] <= sig[24] ? exp[7:0] + 8'd1 : exp[7:0]; // exp shift if m>=2
      result[ 22:0] <= sig[24] ? sig[23:1] : sig[22:0];
    end
    DONE: begin
      // wait for rdy & valid to deliver data
      // maybe allow another val to enter?
      if (W_xfer && D.val) begin
        fnum <= D.op1;
        count <= 5'd0;
        r <= '0;
        q <= '0;
      end
    end
    default: result <= 'x;
    endcase
    
    if (!rst) begin // next state
      state <= next_state;
    end
    else begin
      state <= IDLE;
    end 
  end

  always_comb begin : r_logic
    if (!r[ROOT_BITS+2]) // r >= 0, r_new = 4*r+new_bits - (4q + 1)
      r_new = (r <<< 2) + {{ROOT_BITS{1'b0}},sig[24:23]}
       - $signed({1'b0,q,2'b01});
    else if (r[ROOT_BITS+2]) // r < 0, r_new = 4*r+new_bits + 4q + 3
      r_new = (r <<< 2) + {{ROOT_BITS{1'b0}},sig[24:23]}
       + $signed({1'b0, q, 2'b11});
    else r_new = 'x;
  end

  always_comb begin : q_logic
    q_new = {q[ROOT_BITS-2:0], ~r_new[ROOT_BITS+2]}; // append 1 if r is neg 
  end


  //----------------------------------------------------------------------
  // Outputs
  //----------------------------------------------------------------------

  assign D.rdy = (state==IDLE) || (state==DONE);
  assign W.val = D_reg.val && (state == DONE);

  assign W.pc      = D_reg.pc;
  assign W.seq_num = D_reg.seq_num;
  assign W.waddr   = D_reg.waddr;
  assign W.preg    = D_reg.preg;
  assign W.ppreg   = D_reg.ppreg;
  assign W.is_fp   = D_reg.is_fp;
  assign W.wen     = 1'b1;
  assign W.wdata   = result;

  //----------------------------------------------------------------------
  // Linetracing
  //----------------------------------------------------------------------

`ifndef SYNTHESIS
  function int ceil_div_4( int val );
    return (val / 4) + ((val % 4) > 0 ? 1 : 0);
  endfunction

  int str_len;
  assign str_len = ceil_div_4(p_seq_num_bits) + 2 + // seq_num
                   ceil_div_4(5)              + 1 + // waddr
                   8                          + 1 + // op1
                   8                          + 1 + // op2
                   8;                               // wdata

  function string trace( int trace_level );
    if ( W.val & W.rdy ) begin
      if ( trace_level > 0 )
        trace = $sformatf("%h:%h:%h:%h:%h", W.seq_num,
                          W.waddr, D_reg.op1, D_reg.op2, W.wdata);
      else
        trace = $sformatf("%h", W.seq_num);
    end else begin
      if ( trace_level > 0 )
        trace = {str_len{" "}};
      else
        trace = {(ceil_div_4(p_seq_num_bits)){" "}};
    end
  endfunction
`endif

endmodule

`endif // HW_EXECUTE_EXECUTE_UNITS_L8_FDIV_V
