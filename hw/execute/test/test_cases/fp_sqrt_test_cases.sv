//========================================================================
// fp_div_test_cases.sv
//========================================================================
// Basic smoke tests for FSQRT.S: normal sqrt + IEEE-754 special cases 
// (NaN-input case intentionally deferred — see FDiv.v )
//========================================================================

task run_fp_sqrt_test_cases();

  // sqrt 4.0 = 2.0
  send( 32'h0, 0, 32'h40800000, 'x, 5'd1, OP_FSQRT_S );
  recv( 32'h0, 0, 5'd1, 32'h40000000, 1'b1 );

  // sqrt 1.0 = 1.0
  send( 32'h0, 1, 32'h3F800000, 'x, 5'd2, OP_FSQRT_S );
  recv( 32'h0, 1, 5'd2, 32'h3F800000, 1'b1 );

  // sqrt -1 = qNaN
  send( 32'h0, 2, 32'hBF800000, 'x, 5'd3, OP_FSQRT_S );
  recv( 32'h0, 2, 5'd3, 32'h7FC00000, 1'b1 );

  // sqrt 0 = 0
  send( 32'h0, 3, 32'h00000000, 'x, 5'd4, OP_FSQRT_S );
  recv( 32'h0, 3, 5'd4, 32'h00000000, 1'b1 );

  // sqrt -0 = -0
  send( 32'h0, 4, 32'h80000000, 'x, 5'd5, OP_FSQRT_S );
  recv( 32'h0, 4, 5'd5, 32'h80000000, 1'b1 );

  // sqrt -Inf = qNaN
  send( 32'h0, 5, 32'hFF800000, 'x, 5'd6, OP_FSQRT_S );
  recv( 32'h0, 5, 5'd6, 32'h7FC00000, 1'b1 );

  // sqrt Inf = Inf 
  send( 32'h0, 6, 32'h7F800000, 'x, 5'd7, OP_FSQRT_S );
  recv( 32'h0, 6, 5'd7, 32'h7F800000, 1'b1 );


  
endtask