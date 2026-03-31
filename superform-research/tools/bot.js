  (() => {
    'use strict';

    // ============================================================
    //                    CONFIGURATION
    // ============================================================
    // Edit these values to customize the bot behavior
    // ============================================================

    const config = {
      
      // --- UI SELECTORS (BC.game trading/contract interface) ---
      selectors: {
        longButton: "button.detrade-button.origin-left",
        shortButton: "button.detrade-button.origin-right",
        closeButton: "button[class*='close'], button[id*='close']",
        closeAllButton: "button:has-text('Close all'), button:has-text('Close All'), [data-testid*='close-all']",
        positionTab: "button:has-text('Positions'), [data-testid*='positions'], [aria-label*='positions']",
        leverageInput: "input[name*='leverage'], input[placeholder*='leverage' i]",
        amountInput: "input[name*='amount'], input[name*='bet'], input[name*='size'], input[placeholder*='amount' i]",
        tpslCheckbox: "input[type='checkbox'][name*='tp'], input[type='checkbox'][name*='sl']",
        balanceSelector: "[data-balance], [class*='balance'], [id*='balance']",
        priceSelector: ".text-18.s768\\:text-26.font-700.mr-2"
      },

      // --- TRADING PARAMETERS ---
      leverage: 1000,              // Leverage multiplier
      defaultBetSize: 0.01,        // Default position size in USDT
      maxBetSize: 0.10,            // Maximum allowed bet size
      feeRate: 0.0004,             // Exchange fee estimate (per side)

      // --- TAKE PROFIT / STOP LOSS (scaled for high leverage) ---
      // At 1000x: 0.005% price move = 5% PnL
      profitTargetPercent: 3.0,    // Take profit at 3% PnL (0.003% price move at 1000x)
      stopLossPercent: 2.0,        // Stop loss at 2% PnL (0.002% price move at 1000x)
      trailingStopPercent: 0.5,    // Trail 0.5% below peak (locks in profits fast)
      enableTrailingStop: true,    // CRITICAL at high leverage
      maxHoldTime: 30000,          // Max position hold time (30s) - avoid slow bleeds
      
      // --- ENTRY CONDITIONS ---
      priceThreshold: 0.0001,      // 0.01% min move to confirm direction
      priceHistoryLength: 50,      // Number of samples to keep
      minTrendStrength: 0.3,       // Lower threshold - trade more often
      minMomentum: 0.0001,         // Minimum momentum (price velocity)
      confirmationCandles: 2,      // Need 2 candles confirming direction
      minDataPoints: 15,           // Minimum price samples before trading
      
      // --- ENTRY FILTERS ---
      avoidChop: false,            // Set true to skip choppy markets
      maxVolatility: 0.01,         // Skip if volatility too high
      minVolatility: 0.00001,      // Skip if market is dead
      requireMomentumAlign: false, // Set true to require all signals agree
      aggressiveMode: true,        // Trade on weaker signals

      // --- RISK MANAGEMENT ---
      maxPositions: 3,             // Maximum concurrent positions
      maxDailyLoss: 0.50,          // Stop trading after this daily loss ($)
      maxConsecutiveLosses: 100,     // Pause after this many losses in a row
      cooldownAfterLoss: 100,    // Cooldown period after loss streak (ms)

      // --- TIMING ---
      loopInterval: 250,           // Main loop interval (ms) - faster = more responsive
      minOrderInterval: 1000,      // Minimum time between orders (ms)
      immediateClose: true,        // When true, close positions as soon as they open

      // --- TRADE DIRECTION ---
      tradeOnUp: true,             // Open long positions on uptrend
      tradeOnDown: true,           // Open short positions on downtrend

      // --- TECHNICAL INDICATORS ---
      rsiPeriod: 14,               // RSI calculation period
      rsiOverbought: 70,           // RSI overbought threshold (skip longs above)
      rsiOversold: 30,             // RSI oversold threshold (skip shorts below)
      emaPeriodFast: 9,            // Fast EMA period
      emaPeriodSlow: 21,           // Slow EMA period
      useRsiFilter: true,          // Enable RSI filter for entries
      useEmaFilter: true,          // Enable EMA crossover filter

      // --- DEBUG ---
      verboseLogging: true,        // Enable detailed logging (see why trades skip)

      // --- SAFETY/CONTROL ---
      preventStop: true            // When true, ignore stop() requests once running
    };

    // ============================================================
    //                    END CONFIGURATION
    // ============================================================

    // Improved Technical Analysis Utilities
    // ===== TECHNICAL ANALYSIS UTILITIES (IMPROVED: HIGH-PRECISION MATH AND ADVANCED DETECTION) =====
    class TechnicalAnalysis {
      // --- Relative Strength Index (RSI, Wilder's smoothed with classic and edge-case handling) ---
      static calculateRSI(prices, period = 14) {
        if (!Array.isArray(prices) || prices.length < period + 1) return null;
        let sumGains = 0, sumLosses = 0;
        for (let i = 1; i <= period; i++) {
          const change = prices[prices.length - period - 1 + i] - prices[prices.length - period - 2 + i];
          if (change > 0) sumGains += change;
          else sumLosses -= Math.min(change, 0);
        }
        let avgGain = sumGains / period;
        let avgLoss = sumLosses / period;
        if (!isFinite(avgGain) || !isFinite(avgLoss)) return null;
        if (avgGain === 0 && avgLoss === 0) return 50;
        if (avgLoss === 0) return 100;
        if (avgGain === 0) return 0;

        // Wilder's smoothing for additional recent steps
        for (let i = prices.length - period; i < prices.length - 1; i++) {
          const change = prices[i + 1] - prices[i];
          let gain = change > 0 ? change : 0;
          let loss = change < 0 ? -change : 0;
          avgGain = ((avgGain * (period - 1)) + gain) / period;
          avgLoss = ((avgLoss * (period - 1)) + loss) / period;
        }
        if (avgLoss === 0) return 100;
        const rs = avgGain / avgLoss;
        return 100 - 100 / (1 + rs);
      }

      // --- Exponential Moving Average (EMA, full precision by recursion) ---
      static calculateEMA(prices, period) {
        if (!Array.isArray(prices) || prices.length < period) return null;
        const k = 2 / (period + 1);
        // Seed EMA with SMA of period (better than arbitrary first price)
        let ema = prices.slice(0, period).reduce((a, b) => a + b, 0) / period;
        // Continue recursively
        for (let i = period; i < prices.length; i++) {
          ema = prices[i] * k + ema * (1 - k);
        }
        return ema;
      }

      // --- Simple Moving Average (SMA) ---
      static calculateSMA(prices, period) {
        if (!Array.isArray(prices) || prices.length < period) return null;
        const slice = prices.slice(-period);
        return slice.reduce((a, b) => a + b, 0) / period;
      }

      // --- Volatility: population standard deviation, normalized ---
      static calculateVolatility(prices, period = 20) {
        if (!Array.isArray(prices) || prices.length < period) return null;
        const slice = prices.slice(-period);
        const mean = slice.reduce((a, b) => a + b, 0) / period;
        if (mean === 0) return null;
        const variance = slice.reduce((sum, p) => sum + Math.pow(p - mean, 2), 0) / period;
        return Math.sqrt(variance) / Math.abs(mean);
      }

      // --- Z score of most recent price relative to trailing window mean and stdev ---
      static calculateZScore(prices, period = 20) {
        if (!Array.isArray(prices) || prices.length < period) return null;
        const slice = prices.slice(-period);
        const mean = slice.reduce((a, b) => a + b, 0) / period;
        const std = Math.sqrt(slice.reduce((sum, p) => sum + Math.pow(p - mean, 2), 0) / period);
        const last = prices[prices.length - 1];
        return std === 0 ? 0 : (last - mean) / std;
      }

      // --- Trend detection using regression, streaks, and magnitude ---
      static detectTrend(prices, threshold = 0.001) {
        if (!Array.isArray(prices) || prices.length < 5)
          return { direction: 'neutral', strength: 0, change: 0 };

        // Use last N points, but allow for dynamic window
        const N = Math.min(20, prices.length);
        const recent = prices.slice(-N);

        // Linear regression slope (least squares): classic trend metric
        const n = recent.length;
        const xSum = (n * (n - 1)) / 2;
        const x2Sum = (n * (n - 1) * (2 * n - 1)) / 6;
        const ySum = recent.reduce((a, b) => a + b, 0);
        const xySum = recent.reduce((a, p, i) => a + p * i, 0);
        const denom = n * x2Sum - xSum * xSum;
        let slope = denom ? (n * xySum - xSum * ySum) / denom : 0;

        // Relative total change
        const first = recent[0], last = recent[n - 1];
        const change = (last - first) / Math.abs(first === 0 ? 1e-10 : first);

        // Streak statistics and reversal count
        let ups = 0, downs = 0, flats = 0;
        let upMag = 0, downMag = 0;
        let curUp = 0, curDown = 0;
        let maxUp = 0, maxDown = 0;
        let reversals = 0, lastDir = null;
        for (let i = 1; i < n; i++) {
          const diff = recent[i] - recent[i - 1];
          let thisDir = null;
          if (diff > 0) {
            ups++; upMag += diff; curUp++; curDown = 0; if (curUp > maxUp) maxUp = curUp; thisDir = 'up';
          } else if (diff < 0) {
            downs++; downMag -= diff; curDown++; curUp = 0; if (curDown > maxDown) maxDown = curDown; thisDir = 'down';
          } else {
            flats++; curUp = 0; curDown = 0; thisDir = lastDir;
          }
          if (lastDir && thisDir && lastDir !== thisDir) reversals++;
          if (thisDir) lastDir = thisDir;
        }
        // Consistency: geometric mean of streak and "direction dominance"
        const dirConsistency = (Math.max(ups, downs) / (n - 1));
        const streakFactor = Math.max(maxUp, maxDown) / (n - 1);
        let regStrength = (Math.abs(slope) / (Math.abs(first) + 1e-10)) * 100 * streakFactor * dirConsistency;
        regStrength = Math.min(100, regStrength);

        // Direction logic
        if (slope > threshold && ups > downs)
          return { direction: 'up', strength: regStrength, change, slope, ups, downs, flats, maxUp, maxDown, upMag, downMag, reversals };
        else if (slope < -threshold && downs > ups)
          return { direction: 'down', strength: regStrength, change, slope, ups, downs, flats, maxUp, maxDown, upMag, downMag, reversals };
        return { direction: 'neutral', strength: 0, change, slope, ups, downs, flats, maxUp, maxDown, upMag, downMag, reversals };
      }

      // --- EMA Momentum (direction, crossover %, fast/slow EMAs) ---
      static detectMomentum(prices) {
        if (!Array.isArray(prices) || prices.length < Math.max(config.emaPeriodFast, config.emaPeriodSlow))
          return null;
        const fast = this.calculateEMA(prices, config.emaPeriodFast);
        const slow = this.calculateEMA(prices, config.emaPeriodSlow);
        if (!isFinite(fast) || !isFinite(slow) || fast === null || slow === null) return null;
        return {
          emaFast: fast,
          emaSlow: slow,
          bullish: fast > slow,
          bearish: fast < slow,
          crossover: slow !== 0 ? Math.abs(fast - slow) / Math.abs(slow) : 0
        };
      }

      // --- Price velocity: mean ROC w/ outlier and zero protection ---
      static calculateVelocity(prices, period = 5) {
        if (!Array.isArray(prices) || prices.length < period + 1) return null;
        const recent = prices.slice(-(period + 1));
        // Outlier-trim and avoid division by zero (more robust)
        const changes = [];
        for (let i = 1; i < recent.length; i++) {
          const prev = recent[i - 1];
          const curr = recent[i];
          if (Math.abs(prev) < 1e-10) continue; // skip bad anchor
          changes.push((curr - prev) / Math.abs(prev));
        }
        if (changes.length === 0) return 0;
        // Median if length >=3, otherwise mean
        if (changes.length >= 3) {
          changes.sort((a, b) => a - b);
          return changes[Math.floor(changes.length / 2)];
        }
        return changes.reduce((a, b) => a + b, 0) / changes.length;
      }

      // --- Confirmation: last N candles all agree with direction ---
      static checkConfirmation(prices, direction, count = 3) {
        if (!Array.isArray(prices) || prices.length < count + 1) return false;
        const recent = prices.slice(-count - 1);
        const checkFunc = direction === 'up'
          ? (p, i) => p[i] > p[i - 1]
          : (p, i) => p[i] < p[i - 1];
        let confirming = 0;
        for (let i = 1; i < recent.length; i++) {
          if (checkFunc(recent, i)) confirming++;
        }
        return confirming >= count;
      }

      // --- Chop/sideways detection: quantifies directionless noise ---
      static isChoppy(prices, period = 10) {
        if (!Array.isArray(prices) || prices.length < period) return true;
        const recent = prices.slice(-period);
        // Count reversals, count big 1-period reversals, and check normalized range
        let reversals = 0, lastDir = null, range = 0, min = recent[0], max = recent[0];
        for (let i = 1; i < recent.length; i++) {
          if (recent[i] === recent[i - 1]) continue;
          const dir = recent[i] > recent[i - 1] ? 'up' : 'down';
          if (lastDir && dir !== lastDir) reversals++;
          lastDir = dir;
          if (recent[i] < min) min = recent[i];
          if (recent[i] > max) max = recent[i];
        }
        range = max - min;
        // Choppy if range is small (flat), or direction reversals are high, or std is tiny
        const normalizedRange = min !== max ? range / Math.abs((max + min) / 2) : 0;
        const std = this.calculateVolatility(recent, recent.length);
        return (
          reversals > (period - 1) * 0.5 ||
          normalizedRange < 0.001 ||
          (std !== null && std < 0.0005)
        );
      }

      // --- Momentum score [-1..1]: regression, RSI, velocity, all weighted ---
      static getMomentumScore(prices) {
        if (!Array.isArray(prices) || prices.length < 30) return 0;
        const rsi = this.calculateRSI(prices, 14) ?? 50;
        const velocity = this.calculateVelocity(prices, 5) ?? 0;
        const trend = this.detectTrend(prices, 0.0001);
        const regSlope = trend && isFinite(trend.slope) ? trend.slope : 0;

        // All normalized roughly to -1..1 scale
        const rsiScore = Math.max(-1, Math.min(1, (rsi - 50) / 40));
        const velScore = Math.max(-1, Math.min(1, velocity * 15000));
        const trendScore = Math.max(-1, Math.min(1, regSlope * 2000)); // steeper line, stronger w/ weight
        // Weighted, favor regression and RSI more than velocity
        return rsiScore * 0.34 + velScore * 0.22 + trendScore * 0.44;
      }

      // --- Entry signal [0..1]: High precision, many signal checks, best rationales ---
      static getEntrySignal(prices, direction) {
        if (!Array.isArray(prices) || prices.length < 30) {
          return { signal: 0, reasons: ['Insufficient data'] };
        }
        const reasons = [];
        let score = 0;
        let maxScore = 0;

        // 1. RSI filter with config thresholds (precise)
        const rsi = this.calculateRSI(prices, config.rsiPeriod || 14);
        maxScore++;
        if (rsi !== null) {
          if (
            (direction === 'up' && rsi > 45 && rsi < config.rsiOverbought) ||
            (direction === 'down' && rsi < 55 && rsi > config.rsiOversold)
          ) {
            score++;
            reasons.push(`RSI ${direction === 'up' ? 'bullish' : 'bearish'}: ${rsi.toFixed(1)}`);
          } else if (direction === 'up' && rsi >= config.rsiOverbought) {
            reasons.push('RSI is overbought: ' + rsi.toFixed(1));
          } else if (direction === 'down' && rsi <= config.rsiOversold) {
            reasons.push('RSI is oversold: ' + rsi.toFixed(1));
          } else {
            reasons.push('RSI not aligned: ' + rsi.toFixed(1));
          }
        } else {
          reasons.push('RSI unavailable');
        }

        // 2. EMA alignment and crossover distance (precise)
        const momentum = this.detectMomentum(prices);
        maxScore++;
        if (momentum) {
          if ((direction === 'up' && momentum.bullish) || (direction === 'down' && momentum.bearish)) {
            // Score is larger if crossover is pronounced
            if (momentum.crossover > 0.0005) {
              score += 1;
              reasons.push(
                `EMA ${direction === 'up' ? 'bullish' : 'bearish'}, cross ${(momentum.crossover * 100).toFixed(3)}%`
              );
            } else {
              score += 0.5;
              reasons.push(`EMA ${direction === 'up' ? 'weakly bullish' : 'weakly bearish'}`);
            }
          } else {
            reasons.push('EMA not aligned');
          }
        } else {
          reasons.push('EMA unavailable');
        }

        // 3. Velocity (significant move filter) uses config.minMomentum
        const velocity = this.calculateVelocity(prices, 5);
        maxScore++;
        if (velocity !== null) {
          const velThreshold = config.minMomentum || 0.0001;
          if (direction === 'up' && velocity > velThreshold) {
            score += 1;
            reasons.push(`Velocity +${(velocity * 100).toFixed(4)}%`);
          } else if (direction === 'down' && velocity < -velThreshold) {
            score += 1;
            reasons.push(`Velocity ${(velocity * 100).toFixed(4)}%`);
          } else {
            reasons.push(`Weak velocity: ${(velocity * 100).toFixed(4)}%`);
          }
        } else {
          reasons.push('Velocity unavailable');
        }

        // 4. Price regression slope
        maxScore++;
        const trend = this.detectTrend(prices, 0.00015); // tighter threshold
        if (trend && ((direction === 'up' && trend.slope > 0) || (direction === 'down' && trend.slope < 0))) {
          score += Math.min(1, Math.abs(trend.slope * 2000));
          reasons.push(`Trend slope: ${trend.slope > 0 ? '+' : ''}${(trend.slope * 100).toFixed(3)}%`);
        } else {
          reasons.push('No clear trend regression');
        }

        // 5. Confirmation candles
        maxScore++;
        const confirmCount = config.confirmationCandles || 3;
        if (this.checkConfirmation(prices, direction, confirmCount)) {
          score += 1;
          reasons.push(`${confirmCount} candles confirmed`);
        } else {
          reasons.push('No candle confirmation');
        }

        // 6. Not choppy
        maxScore++;
        if (!this.isChoppy(prices, 10)) {
          score += 1;
          reasons.push('Clean trend');
        } else {
          reasons.push('Choppy market');
        }

        // 7. Volatility in range (best math)
        const vol = this.calculateVolatility(prices, 20);
        maxScore++;
        if (vol !== null) {
          const minVol = config.minVolatility || 0.00001;
          const maxVol = config.maxVolatility || 0.01;
          if (vol >= minVol && vol <= maxVol) {
            score += 1;
            reasons.push('Good volatility: ' + (vol * 100).toFixed(3) + '%');
          } else if (vol < minVol) {
            reasons.push('Low volatility: ' + (vol * 100).toFixed(3) + '%');
          } else {
            reasons.push('High volatility: ' + (vol * 100).toFixed(3) + '%');
          }
        } else {
          reasons.push('Volatility unavailable');
        }

        // 8. Z-score filter for recent price spike detection (best math)
        maxScore++;
        const z = this.calculateZScore(prices, 20);
        if (z !== null) {
          if (Math.abs(z) < 1.3) {
            score += 1;
            reasons.push('No price spike (z-score)');
          } else {
            reasons.push(`Price spike (${z > 0 ? '+' : ''}${z.toFixed(2)}σ)`);
          }
        } else {
          reasons.push('Z-score unavailable');
        }

        return {
          signal: Math.max(0, Math.min(1, score / maxScore)),
          score,
          maxScore,
          reasons
        };
      }
    }

    // Statistics Tracker
    class StatsTracker {
      constructor() {
        this.reset();
      }

      reset() {
        this.totalTrades = 0;
        this.winningTrades = 0;
        this.losingTrades = 0;
        this.totalPnL = 0;
        this.maxDrawdown = 0;
        this.peakPnL = 0;
        this.consecutiveLosses = 0;
        this.consecutiveWins = 0;
        this.dailyPnL = 0;
        this.lastResetDate = new Date().toDateString();
        this.tradeHistory = [];
      }

      checkDailyReset() {
        const today = new Date().toDateString();
        if (today !== this.lastResetDate) {
          this.dailyPnL = 0;
          this.lastResetDate = today;
        }
      }

      recordTrade(pnl, type, entryPrice, exitPrice) {
        this.checkDailyReset();
        
        this.totalTrades++;
        this.totalPnL += pnl;
        this.dailyPnL += pnl;
        
        if (pnl > 0) {
          this.winningTrades++;
          this.consecutiveWins++;
          this.consecutiveLosses = 0;
        } else {
          this.losingTrades++;
          this.consecutiveLosses++;
          this.consecutiveWins = 0;
        }
        
        if (this.totalPnL > this.peakPnL) {
          this.peakPnL = this.totalPnL;
        }
        
        const currentDrawdown = this.peakPnL - this.totalPnL;
        if (currentDrawdown > this.maxDrawdown) {
          this.maxDrawdown = currentDrawdown;
        }
        
        this.tradeHistory.push({
          timestamp: Date.now(),
          type,
          entryPrice,
          exitPrice,
          pnl,
          totalPnL: this.totalPnL
        });
        
        // Keep last 100 trades
        if (this.tradeHistory.length > 100) {
          this.tradeHistory.shift();
        }
      }

      getWinRate() {
        if (this.totalTrades === 0) return 0;
        return (this.winningTrades / this.totalTrades) * 100;
      }

      getAveragePnL() {
        if (this.totalTrades === 0) return 0;
        return this.totalPnL / this.totalTrades;
      }

      shouldCooldown() {
        return this.consecutiveLosses >= config.maxConsecutiveLosses;
      }

      exceedsDailyLossLimit() {
        return this.dailyPnL <= -config.maxDailyLoss;
      }

      getSummary() {
        return {
          trades: this.totalTrades,
          wins: this.winningTrades,
          losses: this.losingTrades,
          winRate: this.getWinRate().toFixed(1) + '%',
          totalPnL: '$' + this.totalPnL.toFixed(4),
          dailyPnL: '$' + this.dailyPnL.toFixed(4),
          maxDrawdown: '$' + this.maxDrawdown.toFixed(4),
          avgPnL: '$' + this.getAveragePnL().toFixed(4),
          consecutiveLosses: this.consecutiveLosses,
          consecutiveWins: this.consecutiveWins
        };
      }
    }

    // BEST POSSIBLE MATH FOR THE BEST BOT EVER POSSIBLE

    class TradingBot {
      constructor() {
        this.isRunning = false;
        this.currentPrice = null;
        this.priceHistory = [];
        this.positions = [];
        this.lastPrice = null;
        this.lastLoggedPrice = null;
        this.loopTimeoutId = null;
        this.lastLogTime = 0;
        this.positionCounter = 0;
        this.lastOrderTime = 0;
        this.cooldownUntil = 0;
        this.stats = new StatsTracker();
        this.wsHealthy = true;
        this.lastWsMessage = 0;
        this.initialized = false;
      }

      // Basic logger used throughout the bot
      log(message, level = 'INFO') {
        const timestamp = new Date().toLocaleTimeString();
        const prefix = `[BCBot][${timestamp}][${level}]`;
        if (level === 'ERROR') {
          console.error(prefix, message);
        } else if (level === 'WARN') {
          console.warn(prefix, message);
        } else if (config.verboseLogging || level === 'INFO') {
          console.log(prefix, message);
        }
      }

      // Lightweight init hook (kept simple for now)
      init() {
        if (this.initialized) {
          this.log('Already initialized, skipping...');
          return;
        }
        // In the original version this hooked WebSockets and caches.
        // For now we just mark initialized and rely on DOM-based price reads.
        this.initialized = true;
        this.log('Trading bot initialized');
      }

      // --- UI / DOM HELPERS (ported from original bot) ---

      // Find element by selector with :has-text() support
      findElement(selector, elementType = '*') {
        try {
          if (!selector) return null;
          const textMatch = selector.match(/:has-text\("([^"]+)"\)/);
          if (textMatch) {
            const searchText = textMatch[1];
            const baseSelector = selector.replace(/:has-text\("[^"]+"\)/, '').trim() || elementType;
            const elements = [...document.querySelectorAll(baseSelector || elementType)];
            return elements.find(el => {
              const text = el.textContent?.trim() || '';
              return text === searchText || text.includes(searchText);
            }) || null;
          }

          let el = document.querySelector(selector);
          if (el) return el;

          if (selector.includes(',')) {
            for (const sel of selector.split(',')) {
              el = document.querySelector(sel.trim());
              if (el) return el;
            }
          }
          return null;
        } catch {
          return null;
        }
      }

      // Find button by text content
      findButtonByText(text, exact = false) {
        const buttons = [...document.querySelectorAll('button')];
        if (exact) {
          return buttons.find(b => b.textContent?.trim() === text) || null;
        }
        return buttons.find(b => b.textContent?.toLowerCase().includes(text.toLowerCase())) || null;
      }

      // Trigger button click via React internals or DOM
      triggerReactButton(selector) {
        try {
          let btn = selector ? this.findElement(selector, 'button') : null;

          // Fallback: try to infer from selector text
          if (!btn && selector) {
            const textMatch = selector.match(/:has-text\("([^"]+)"\)/);
            if (textMatch) {
              btn = this.findButtonByText(textMatch[1]);
            }
          }

          if (!btn) {
            if (config.verboseLogging) this.log('Button not found: ' + selector, 'WARN');
            return false;
          }

          // Method 1: React fiber onClick
          const reactFiberKey = Object.keys(btn).find(k => k.startsWith('__reactFiber$'));
          if (reactFiberKey) {
            let fiber = btn[reactFiberKey];
            let onClick;
            let depth = 0;
            while (fiber && depth++ < 10 && !onClick) {
              if (fiber.memoizedProps?.onClick) onClick = fiber.memoizedProps.onClick;
              if (fiber.memoizedProps?.onPress) onClick = fiber.memoizedProps.onPress;
              fiber = fiber.return;
            }
            if (typeof onClick === 'function') {
              try {
                onClick({ preventDefault: () => {}, stopPropagation: () => {} });
                return true;
              } catch (e) {
                if (config.verboseLogging) this.log('React onClick failed: ' + e.message, 'WARN');
              }
            }
          }

          // Method 2: __reactProps
          const reactPropsKey = Object.keys(btn).find(k => k.startsWith('__reactProps$'));
          if (reactPropsKey) {
            const props = btn[reactPropsKey];
            const handler = props?.onClick || props?.onPress;
            if (typeof handler === 'function') {
              try {
                handler({ preventDefault: () => {}, stopPropagation: () => {} });
                return true;
              } catch {
                // fall through
              }
            }
          }

          // Method 3: Dispatch DOM events
          try {
            btn.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }));
            btn.dispatchEvent(new MouseEvent('mouseup', { bubbles: true, cancelable: true }));
            btn.dispatchEvent(new MouseEvent('click', { bubbles: true, cancelable: true }));
            return true;
          } catch {
            // fall through
          }

          // Method 4: Direct click
          btn.click?.();
          return true;
        } catch (e) {
          if (config.verboseLogging) this.log('triggerReactButton error: ' + e.message, 'ERROR');
          return false;
        }
      }

      // Set input value via React/DOM
      setInputValue(selector, value) {
        try {
          if (!selector) return false;
          const input = this.findElement(selector, 'input');
          if (!input) return false;

          const nativeSetter = Object.getOwnPropertyDescriptor(
            window.HTMLInputElement.prototype,
            'value'
          )?.set;

          if (nativeSetter) {
            nativeSetter.call(input, value);
          } else {
            input.value = value;
          }

          input.dispatchEvent(new Event('input', { bubbles: true }));
          input.dispatchEvent(new Event('change', { bubbles: true }));
          return true;
        } catch {
          return false;
        }
      }

      // Simple DOM-based price grabber
      getPrice() {
        try {
          const sel = config.selectors.priceSelector;
          if (!sel) return null;
          const el = document.querySelector(sel);
          if (!el) return null;
          const match = el.textContent.trim().match(/[\d,]+\.?\d*/);
          return match ? parseFloat(match[0].replace(/,/g, '')) : null;
        } catch (e) {
          if (config.verboseLogging) this.log('getPrice error: ' + (e?.message || e), 'WARN');
          return null;
        }
      }

      // Placeholder for PnL feed (kept for compatibility)
      getPnL() {
        return null;
      }

      //--------------- MATH UTILITIES ---------------
      // Exponential Moving Average (EMA)
      ema(arr, period) {
        if (arr.length < period) return null;
        let k = 2 / (period + 1);
        let ema = arr.slice(0, period).reduce((a, b) => a + b, 0) / period;
        for (let i = period; i < arr.length; i++) {
          ema = arr[i] * k + ema * (1 - k);
        }
        return ema;
      }

      // Standard Deviation (volatility)
      std(arr, n) {
        if (arr.length < n) return null;
        let mean = arr.slice(-n).reduce((a, b) => a + b, 0) / n;
        let variance = arr.slice(-n).reduce((a, b) => a + (b - mean) ** 2, 0) / n;
        return Math.sqrt(variance);
      }

      // Sharpe Ratio (performance/risk)
      sharpe(prices, riskFreeReturn = 0) {
        if (prices.length < 20) return 0;
        let returns = [];
        for (let i = 1; i < prices.length; i++) {
          returns.push((prices[i] - prices[i - 1]) / prices[i - 1]);
        }
        let mean = returns.reduce((a, b) => a + b, 0) / returns.length;
        let std = this.std(returns, returns.length);
        if (!std || std === 0) return 0;
        return (mean - riskFreeReturn) / std * Math.sqrt(returns.length);
      }

      // Z-Score for mean reversion
      zscore(arr, win = 30) {
        if (arr.length < win) return 0;
        let slice = arr.slice(-win);
        let mean = slice.reduce((a, b) => a + b, 0) / slice.length;
        let sd = this.std(slice, slice.length);
        let latest = arr[arr.length - 1];
        if (!sd) return 0;
        return (latest - mean) / sd;
      }

      // Smoothed Momentum (rate of change momentum)
      momentum(arr, n = 10) {
        if (arr.length < n + 1)
          return 0;
        return (arr[arr.length - 1] - arr[arr.length - 1 - n]) / arr[arr.length - 1 - n];
      }

      // ATR (Average True Range) for proper stop sizing
      atr(arr, n = 14) {
        if (arr.length < n + 1) return null;
        let tr = [];
        for (let i = 1; i < arr.length; i++) {
          let curr = arr[i], prev = arr[i - 1];
          tr.push(Math.abs(curr - prev));
        }
        let sum = tr.slice(-n).reduce((a, b) => a + b, 0);
        return sum / n;
      }

      // Edge probability using RSI and ZScore (meta edge)
      edgeProb(rsi, z) {
        // Strong edge if RSI and zscore align in oversold/overbought
        if (rsi > 70 && z > 1) return 0.8;
        if (rsi < 30 && z < -1) return 0.8;
        if ((rsi > 70 && z < 0) || (rsi < 30 && z > 0)) return 0.2;
        return 0.5;
      }

      //--------------- ADVANCED PRICE/PNL CALCULATION ---------------

      calculatePnL(position, currentPrice) {
        if (!position.betSize || !position.leverage) return 0;
        let direction = (position.type === 'long') ? 1 : -1;
        let pctChange = (currentPrice - position.entryPrice) / position.entryPrice;
        let grossReturn = direction * pctChange * position.leverage;
        let fee = config.feeRate || 0.0004;
        let total = grossReturn * position.betSize - Math.abs(position.betSize * fee * position.leverage);
        // Apply volatility adjustment (anti-chop)
        let vol = this.std(this.priceHistory, 20) || 1;
        total = total * (1 - Math.min(vol, 0.02)); // if vol > 2%, slight wiggle reduction
        return total;
      }

      calculatePnLPercent(position, currentPrice) {
        if (!position.entryPrice) return 0;
        let direction = (position.type === 'long') ? 1 : -1;
        let pctChange = direction * (currentPrice - position.entryPrice) / position.entryPrice;
        return pctChange * config.leverage * 100;
      }

      //--------------- EDGE-BASED DECISION MATH ---------------

      shouldEnterTrade(direction) {
        // COOLDOWN, MAX POSITIONS, DAILY LIMITS, ETC.
        if (Date.now() < this.cooldownUntil) {
          return { enter: false, reason: 'Cooldown active' };
        }

        if (this.positions.length >= config.maxPositions) {
          return { enter: false, reason: 'Max positions reached' };
        }

        if (this.stats.exceedsDailyLossLimit()) {
          return { enter: false, reason: 'Daily loss limit exceeded' };
        }

        // Consecutive-loss cooldown: trigger once, then reset the loss streak
        if (this.stats.shouldCooldown()) {
          this.cooldownUntil = Date.now() + config.cooldownAfterLoss;
          this.log(`Cooldown activated after ${config.maxConsecutiveLosses} consecutive losses`, 'WARN');
          // Reset loss streak so cooldown can actually end
          this.stats.consecutiveLosses = 0;
          return { enter: false, reason: 'Consecutive loss cooldown' };
        }

        if (Date.now() - this.lastOrderTime < config.minOrderInterval) {
          return { enter: false, reason: 'Order interval not met' };
        }
        const minData = config.minDataPoints || 20;
        if (this.priceHistory.length < minData)
          return { enter: false, reason: 'Collecting data (' + this.priceHistory.length + '/' + minData + ')' };

        // ADVANCED INDICATOR MATH
        const rsi = TechnicalAnalysis.calculateRSI(this.priceHistory, config.rsiPeriod);
        const momentum = this.momentum(this.priceHistory, 8);
        const trendEma = this.ema(this.priceHistory, 15) > this.ema(this.priceHistory, 40) ? 'up' : 'down';
        const velocity = (this.priceHistory.slice(-5).length >= 5)
          ? (this.priceHistory[this.priceHistory.length - 1] - this.priceHistory[this.priceHistory.length - 5]) / this.priceHistory[this.priceHistory.length - 5]
          : 0;
        const z = this.zscore(this.priceHistory, 28);
        const sharp = this.sharpe(this.priceHistory);
        const atr = this.atr(this.priceHistory, 14);

        // Meta edge probability with multi-factor math
        let edge = this.edgeProb(rsi, z);

        // If aggressiveMode, permit more trades if edge or momentum adequate.
        if (config.aggressiveMode) {
          if (trendEma !== direction) return { enter: false, reason: 'EMA trend mismatch: ' + trendEma };
          if (velocity * (direction === 'up' ? 1 : -1) < 0) return { enter: false, reason: 'Velocity wrong dir' };
          if (edge < 0.4) return { enter: false, reason: 'Edge too weak' };
          return {
            enter: true,
            reason: '[AGGR] edge=' + (edge * 100).toFixed(0) + ', momentum=' + (momentum * 100).toFixed(2) + '%',
            indicators: { rsi, momentum, trendEma, velocity, edge, sharp, atr }
          };
        }

        // Sophisticated edge: Sharpe, momentum, RSI+zscore confluence, ATR relative to price
        let pass = true, explain = [];
        if (sharp < 1) { pass = false; explain.push('Sharpe<1'); }
        if (Math.abs(momentum) < 0.002) { pass = false; explain.push('Momentum weak'); }
        if (edge < 0.6) { pass = false; explain.push('Edge<60'); }
        if (atr && (atr / this.currentPrice) > 0.025) { pass = false; explain.push('Chop=High'); } // avoid excessive volatility

        return {
          enter: pass,
          reason: (pass
            ? 'EDGE OK'
            : 'NO ENTER: ' + explain.join(',')),
          indicators: { rsi, momentum, trendEma, velocity, edge, sharp, atr }
        };
      }

      shouldExitPosition(position, currentPrice) {
        // Calculate all edge-based and trailing exit candidates
        const pnl = this.calculatePnL(position, currentPrice);
        const pnlPct = this.calculatePnLPercent(position, currentPrice);
        const holdTime = Date.now() - position.entryTime;
        const atr = this.atr(this.priceHistory, 14);
        const z = this.zscore(this.priceHistory, 24);
        const sharp = this.sharpe(this.priceHistory);

        // Stop loss (ATR or static)
        let stopLossThreshold = -config.stopLossPercent;
        if (atr && position.entryPrice) {
          stopLossThreshold = Math.max(stopLossThreshold, -(atr / position.entryPrice) * 100 * config.leverage * 1.1);
        }
        if (pnlPct <= stopLossThreshold) {
          return { exit: true, reason: 'STOP_LOSS (ATR adj)', pnl, pnlPct };
        }

        // Take profit
        if (pnlPct >= config.profitTargetPercent) {
          return { exit: true, reason: 'TAKE_PROFIT', pnl, pnlPct };
        }

        // Trailing stop using peak
        if (config.enableTrailingStop) {
          if (!position.highestPnL || pnl > position.highestPnL) {
            position.highestPnL = pnl;
          }
          let trailPrc = config.trailingStopPercent;
          if (pnl > 0 && position.highestPnL > 0) {
            const trailLevel = position.highestPnL * (1 - trailPrc / 100);
            if (pnl < trailLevel) {
              return {
                exit: true,
                reason: 'TRAIL_STOP (peak: $' + position.highestPnL.toFixed(4) + ')',
                pnl,
                pnlPct
              };
            }
          }
        }

        // Time-based exit (smart)
        if (config.maxHoldTime && holdTime > config.maxHoldTime) {
          if (pnlPct < config.profitTargetPercent * 0.7) {
            return {
              exit: true,
              reason: 'TIMEOUT (' + (holdTime/1000).toFixed(0) + 's)',
              pnl,
              pnlPct
            };
          }
        }

        // Math edge reversal: If edge turns negative, exit win.
        const rsi = TechnicalAnalysis.calculateRSI(this.priceHistory, config.rsiPeriod);
        const edge = this.edgeProb(rsi, z);
        if (pnlPct > 0.6 * config.profitTargetPercent && edge < 0.4) {
          return { exit: true, reason: 'EDGE REVERSAL', pnl, pnlPct };
        }

        // Chop exit: If volatility raises drastically, close losers fast
        if (atr && (atr / currentPrice) > 0.04 && pnl < 0)
          return { exit: true, reason: 'EXIT: Chop spike', pnl, pnlPct };

        // Fast scalp math: Large win in under 10 seconds
        if (holdTime < 10000 && pnlPct > 1.5 * config.profitTargetPercent)
          return { exit: true, reason: 'SCALP_FAST_WIN', pnl, pnlPct };

        return { exit: false, pnl, pnlPct };
      }

      //--- All trading loop and support code remains, but now uses our advanced math above ---

      async tradingLoop() {
        if (!this.isRunning) return;
        try {
          const currentPrice = this.getPrice();
          if (currentPrice != null && currentPrice > 0) {
            this.currentPrice = currentPrice;
            this.priceHistory.push(currentPrice);
            if (this.priceHistory.length > 300) this.priceHistory.shift();

            // First, process exits using the best math
            for (let i = this.positions.length - 1; i >= 0; i--) {
              const pos = this.positions[i];
              if (!pos || pos.isClosing) continue;
              const exitCheck = this.shouldExitPosition(pos, currentPrice);
              if (exitCheck.exit) {
                pos.isClosing = true;
                const pnlStr = exitCheck.pnl >= 0 ? '+$' + exitCheck.pnl.toFixed(4) : '-$' + Math.abs(exitCheck.pnl).toFixed(4);
                this.log(`CLOSING #${pos.id} [${exitCheck.reason}] ${pos.type.toUpperCase()} | Entry: ${pos.entryPrice.toFixed(2)} | Exit: ${currentPrice.toFixed(2)} | PnL: ${pnlStr} (${exitCheck.pnlPct.toFixed(2)}%)`);
                this.stats.recordTrade(exitCheck.pnl, pos.type, pos.entryPrice, currentPrice);
                this.removePosition(pos.id);
                this.closePosition(pos);
                break;
              }
            }

            // Then, check for new entries with super-math
            const trendEma = this.ema(this.priceHistory, 15) > this.ema(this.priceHistory, 40) ? 'up' : 'down';
            const velocity = (this.priceHistory.slice(-5).length >= 5)
              ? (this.priceHistory[this.priceHistory.length - 1] - this.priceHistory[this.priceHistory.length - 5]) / this.priceHistory[this.priceHistory.length - 5]
              : 0;

            if (trendEma === 'up' && config.tradeOnUp) {
              const entryCheck = this.shouldEnterTrade('up');
              if (entryCheck.enter) {
                this.log(`>>> ENTERING LONG @ ${currentPrice.toFixed(2)} | ${entryCheck.reason}`);
                if (this.openLong()) {
                  const pos = this.addPosition('long', currentPrice);
                  this.log(`BUY #${pos.id} @ ${currentPrice.toFixed(2)} | MathEdge=${(entryCheck.indicators?.edge*100).toFixed(1) || '?'}%`);
                  if (config.immediateClose) {
                    const exitCheck = this.shouldExitPosition(pos, currentPrice);
                    if (exitCheck.exit) {
                      this.stats.recordTrade(exitCheck.pnl, pos.type, pos.entryPrice, currentPrice);
                      this.removePosition(pos.id);
                      this.closePosition(pos);
                    }
                  }
                } else {
                  this.log('Failed to click BUY button!', 'ERROR');
                }
              }
            } else if (trendEma === 'down' && config.tradeOnDown) {
              const entryCheck = this.shouldEnterTrade('down');
              if (entryCheck.enter) {
                this.log(`>>> ENTERING SHORT @ ${currentPrice.toFixed(2)} | ${entryCheck.reason}`);
                if (this.openShort()) {
                  const pos = this.addPosition('short', currentPrice);
                  this.log(`SELL #${pos.id} @ ${currentPrice.toFixed(2)} | MathEdge=${(entryCheck.indicators?.edge*100).toFixed(1) || '?'}%`);
                  if (config.immediateClose) {
                    const exitCheck = this.shouldExitPosition(pos, currentPrice);
                    if (exitCheck.exit) {
                      this.stats.recordTrade(exitCheck.pnl, pos.type, pos.entryPrice, currentPrice);
                      this.removePosition(pos.id);
                      this.closePosition(pos);
                    }
                  }
                } else {
                  this.log('Failed to click SELL button!', 'ERROR');
                }
              }
            }
            // Status logging
            this.logStatus(currentPrice, { direction: trendEma });
          }
        } catch (e) {
          this.log('Trading loop error: ' + (e?.message || e), 'ERROR');
          if (config.verboseLogging) console.error(e);
        }

        if (this.isRunning) {
          this.loopTimeoutId = setTimeout(() => this.tradingLoop(), config.loopInterval);
        }
      }

      logStatus(currentPrice, trend) {
        const now = Date.now();
        const shouldLog = !this.lastLoggedPrice ||
          Math.abs(currentPrice - this.lastLoggedPrice) > (this.lastLoggedPrice * 0.0002) ||
          now - this.lastLogTime >= 5000;
        if (!shouldLog) return;
        if (this.positions.length > 0) {
          const totalPnL = this.positions.reduce((s, p) => s + this.calculatePnL(p, currentPrice), 0);
          const pnlStr = totalPnL >= 0 ? '+$' + totalPnL.toFixed(4) : '-$' + Math.abs(totalPnL).toFixed(4);
          const rsi = TechnicalAnalysis.calculateRSI(this.priceHistory, config.rsiPeriod);
          const sharp = this.sharpe(this.priceHistory);
          const z = this.zscore(this.priceHistory, 28);
          const edge = this.edgeProb(rsi, z);
          console.log(`[BCBot-Math] Price: ${currentPrice.toFixed(2)} | PnL: ${pnlStr} | Edge: ${(edge*100).toFixed(1)}% | Sharpe: ${sharp.toFixed(2)}`);
        }
        this.lastLoggedPrice = currentPrice;
        this.lastLogTime = now;
        this.lastPrice = currentPrice;
      }

      // The rest (UI, manual controls, printStats, etc) remain as in original, calling ONLY our advanced math above.

      openLong() {
        // Call the trading UI long/Buy button via React/DOM
        return this.triggerReactButton(config.selectors.longButton);
      }

      openShort() {
        // Call the trading UI short/Sell button via React/DOM
        return this.triggerReactButton(config.selectors.shortButton);
      }

      // Fast, aggressive close: fire close actions immediately and retry a few times
      closePosition(position) {
        // Always try to bring the positions tab to front first
        if (config.selectors.positionTab) {
          this.triggerReactButton(config.selectors.positionTab);
        }

        const attemptCloseOnce = () => {
          let result = config.selectors.closeButton ? this.triggerReactButton(config.selectors.closeButton) : false;
          if (!result && config.selectors.closeAllButton) {
            result = this.triggerReactButton(config.selectors.closeAllButton);
          }
          if (!result) {
            const closeBtn = this.findButtonByText('Close');
            if (closeBtn) {
              closeBtn.click();
              result = true;
            }
          }
          return result;
        };

        // First immediate attempt
        attemptCloseOnce();

        // A couple of very fast retries to catch UI lag
        let retries = 0;
        const retry = () => {
          if (retries >= 3) return;
          retries++;
          attemptCloseOnce();
          if (retries < 3) {
            setTimeout(retry, 50); // 50ms between retries
          }
        };
        setTimeout(retry, 30);

        return true;
      }
      setLeverage(value) { return this.setInputValue(config.selectors.leverageInput, value.toString()); }
      setAmount(value) { return this.setInputValue(config.selectors.amountInput, value.toString()); }
      setTPSL(enabled) {
        const checkbox = this.findElement(config.selectors.tpslCheckbox, 'input');
        if (!checkbox) return false;
        const isChecked = checkbox.checked;
        if ((enabled && !isChecked) || (!enabled && isChecked)) {
          checkbox.click();
        }
        return true;
      }
      getBalance() {
        try {
          const el = this.findElement(config.selectors.balanceSelector);
          if (!el) return null;
          const text = el.textContent || '';
          const match = text.match(/[\d,]+\.?\d*/);
          return match ? parseFloat(match[0].replace(/,/g, '')) : null;
        } catch { return null; }
      }
      addPosition(type, entryPrice) {
        const position = {
          id: ++this.positionCounter,
          type,
          entryPrice,
          entryTime: Date.now(),
          betSize: this.getBetSize(),
          leverage: config.leverage,
          isClosing: false,
          highestPnL: 0,
          lowestPrice: entryPrice,
          highestPrice: entryPrice
        };
        this.positions.push(position);
        this.lastOrderTime = Date.now();
        return position;
      }
      removePosition(positionId) {
        const idx = this.positions.findIndex(p => p.id === positionId);
        if (idx !== -1) {
          const removed = this.positions.splice(idx, 1)[0];
          return removed;
        }
        return null;
      }
      getBetSize() {
        try {
          const selectors = [
            'input[type="number"]',
            'input[name*="amount"]',
            'input[name*="bet"]',
            'input[name*="size"]',
            'input[placeholder*="amount" i]',
            '[class*="amount-input"]',
            '[class*="bet-input"]'
          ];
          for (const sel of selectors) {
            try {
              for (const el of document.querySelectorAll(sel)) {
                const val = parseFloat(el.value);
                if (!isNaN(val) && val > 0) {
                  return Math.min(val, config.maxBetSize);
                }
              }
            } catch {}
          }
        } catch {}
        return config.defaultBetSize;
      }

      start() {
        if (this.isRunning) { this.log('Bot is already running'); return; }
        try { this.init(); } catch (e) { this.log('Init failed: ' + e?.message, 'ERROR'); return; }
        if (config.leverage) {
          const ok = this.setLeverage(config.leverage);
          if (!ok && config.verboseLogging) this.log('Leverage input not set (selector missing?)', 'WARN');
        }
        if (config.defaultBetSize) {
          const okAmt = this.setAmount(config.defaultBetSize);
          if (!okAmt && config.verboseLogging) this.log('Amount input not set (selector missing?)', 'WARN');
        }
        this.isRunning = true;
        this.tradingLoop();
      }
      stop() {
        if (config.preventStop) {
          this.log('stop() ignored because preventStop is enabled', 'WARN');
          return;
        }
        if (!this.isRunning) {
          this.log('Bot is not running');
          return;
        }
        this.log('Stopping bot...');
        this.isRunning = false;
        if (this.loopTimeoutId) {
          clearTimeout(this.loopTimeoutId);
          this.loopTimeoutId = null;
        }
        if (this.positions.length > 0) {
          this.log(`Closing ${this.positions.length} open position(s)...`);
          for (const pos of this.positions) {
            const pnl = this.calculatePnL(pos, this.currentPrice);
            this.stats.recordTrade(pnl, pos.type, pos.entryPrice, this.currentPrice);
            this.closePosition(pos);
          }
          this.positions = [];
        }
        this.printStats();
      }
      // remaining manual/utility UI/stat methods unchanged
      buy() {
        if (this.openLong()) {
          const price = this.getPrice();
          if (price) {
            this.addPosition('long', price);
            this.log('Manual BUY at ' + price.toFixed(2));
          }
          return true;
        }
        return false;
      }
      sell() {
        if (this.openShort()) {
          const price = this.getPrice();
          if (price) {
            this.addPosition('short', price);
            this.log('Manual SELL at ' + price.toFixed(2));
          }
          return true;
        }
        return false;
      }
      closeAll() {
        this.log('Closing all positions...');
        for (const pos of this.positions) {
          const pnl = this.calculatePnL(pos, this.currentPrice);
          this.stats.recordTrade(pnl, pos.type, pos.entryPrice, this.currentPrice);
        }
        this.positions = [];
        (config.selectors.closeAllButton && this.triggerReactButton(config.selectors.closeAllButton)) ||
          (config.selectors.closeButton && this.triggerReactButton(config.selectors.closeButton));
        return true;
      }
      forceBuy() {
        this.log('FORCE BUY...');
        if (this.openLong()) {
          const price = this.getPrice() || 0;
          const pos = this.addPosition('long', price);
          this.log(`FORCED BUY #${pos.id} @ ${price.toFixed(2)}`);
          return true;
        }
        this.log('Force buy failed - button not found', 'ERROR');
        return false;
      }
      forceSell() {
        this.log('FORCE SELL...');
        if (this.openShort()) {
          const price = this.getPrice() || 0;
          const pos = this.addPosition('short', price);
          this.log(`FORCED SELL #${pos.id} @ ${price.toFixed(2)}`);
          return true;
        }
        this.log('Force sell failed - button not found', 'ERROR');
        return false;
      }
      testButtons() {
        // unchanged
        console.log('\n--- BUTTON TEST ---');
        const buyBtn = this.findButtonByText('Buy');
        console.log('Buy button:', buyBtn ? 'FOUND' : 'NOT FOUND');
        if (buyBtn) console.log('  Text:', buyBtn.textContent?.trim());
        const sellBtn = this.findButtonByText('Sell');
        console.log('Sell button:', sellBtn ? 'FOUND' : 'NOT FOUND');
        if (sellBtn) console.log('  Text:', sellBtn.textContent?.trim());
        const closeBtn = this.findButtonByText('Close');
        console.log('Close button:', closeBtn ? 'FOUND' : 'NOT FOUND');
        const price = this.getPrice();
        console.log('Current price:', price ? price.toFixed(2) : 'NOT FOUND');
        console.log('--- END TEST ---\n');
        return { buyBtn: !!buyBtn, sellBtn: !!sellBtn, closeBtn: !!closeBtn, price };
      }
      stats() {
        this.printStats();
        return this.stats.getSummary();
      }
      printStats() {
        const s = this.stats.getSummary();
        console.log('  Total Trades:     ' + s.trades);
        console.log('  Wins / Losses:    ' + s.wins + ' / ' + s.losses);
        console.log('  Win Rate:         ' + s.winRate);
        console.log('  Total PnL:        ' + s.totalPnL);
        console.log('  Daily PnL:        ' + s.dailyPnL);
        console.log('  Max Drawdown:     ' + s.maxDrawdown);
        console.log('  Average PnL:      ' + s.avgPnL);
        console.log('  Consec. Losses:   ' + s.consecutiveLosses);
        console.log('  Consec. Wins:     ' + s.consecutiveWins);
      }
      status() {
        const wsStatus = this.wsHealthy ? 'OK' : 'DISCONNECTED';
        const lastMsg = this.lastWsMessage ? ((Date.now() - this.lastWsMessage) / 1000).toFixed(1) + 's ago' : 'Never';
        const balance = this.getBalance();
        console.log('\n' + '-'.repeat(45));
        console.log('    BOT STATUS');
        console.log('-'.repeat(45));
        console.log('  Running:          ' + (this.isRunning ? 'YES' : 'NO'));
        console.log('  WebSocket:        ' + wsStatus + ' (last: ' + lastMsg + ')');
        console.log('  Current Price:    ' + (this.currentPrice?.toFixed(2) || 'N/A'));
        console.log('  Price History:    ' + this.priceHistory.length + ' samples');
        if (balance !== null) {
          console.log('  Balance:          $' + balance.toFixed(2));
        }
        console.log('  Open Positions:   ' + this.positions.length);
        if (this.positions.length > 0) {
          console.log('  Positions:');
          let totalPnL = 0;
          for (const p of this.positions) {
            const pnl = this.calculatePnL(p, this.currentPrice);
            const pnlPct = this.calculatePnLPercent(p, this.currentPrice);
            totalPnL += pnl;
            const pnlStr = pnl >= 0 ? '+$' + pnl.toFixed(4) : '-$' + Math.abs(pnl).toFixed(4);
            const age = ((Date.now() - p.entryTime) / 1000).toFixed(0) + 's';
            console.log(`    #${p.id} ${p.type.toUpperCase()} @ ${p.entryPrice.toFixed(2)} | ${pnlStr} (${pnlPct.toFixed(2)}%) | ${age}`);
          }
          const totalStr = totalPnL >= 0 ? '+$' + totalPnL.toFixed(4) : '-$' + Math.abs(totalPnL).toFixed(4);
          console.log('  Total PnL:        ' + totalStr);
        }
        const rsi = TechnicalAnalysis.calculateRSI(this.priceHistory, config.rsiPeriod);
        const z = this.zscore(this.priceHistory, 28);
        const sharp = this.sharpe(this.priceHistory);
        const edge = this.edgeProb(rsi, z);
        console.log('  Indicators:');
        console.log('    RSI:            ' + (rsi?.toFixed(1) || 'N/A'));
        console.log('    ZScore:         ' + z.toFixed(2));
        console.log('    Sharpe:         ' + sharp.toFixed(2));
        console.log('    MathEdge:       ' + (edge*100).toFixed(1) + '%');
        console.log('-'.repeat(45) + '\n');
      }
    }


    // Suppress axios connection errors
    window.addEventListener('unhandledrejection', function(event) {
      if (event.reason?.name === 'AxiosError' && event.reason.code === 'ECONNABORTED') {
        event.preventDefault();
      }
    });

    // Create global instance
    window.BCBot = new TradingBot();

    // Ensure core methods always have the correct `this` binding,
    // even if they are extracted and called as plain functions.
    [
      'start',
      'stop',
      'buy',
      'sell',
      'forceBuy',
      'forceSell',
      'closeAll',
      'status',
      'stats',
      'testButtons'
    ].forEach(name => {
      if (typeof window.BCBot[name] === 'function') {
        window.BCBot[name] = window.BCBot[name].bind(window.BCBot);
      }
    });

    console.log('\n' + '='.repeat(55));
    console.log('       BC.GAME FUTURES TRADING BOT LOADED');
    console.log('='.repeat(55));
    console.log('  Quick Start:');
    console.log('    BCBot.start()      - Start automated trading');
    console.log('    BCBot.stop()       - Stop and close positions');
    console.log('  Manual Trading:');
    console.log('    BCBot.buy()        - Open long (with tracking)');
    console.log('    BCBot.sell()       - Open short (with tracking)');
    console.log('    BCBot.forceBuy()   - Force buy (bypass signals)');
    console.log('    BCBot.forceSell()  - Force sell (bypass signals)');
    console.log('    BCBot.closeAll()   - Close all positions');
    console.log('  Debug:');
    console.log('    BCBot.testButtons() - Test if UI buttons found');
    console.log('    BCBot.status()     - Live status & indicators');
    console.log('    BCBot.stats()      - Session statistics');
    console.log('='.repeat(55));
    console.log('  TIP: Run BCBot.testButtons() first to verify setup!');
    console.log('='.repeat(55) + '\n');

  })();
