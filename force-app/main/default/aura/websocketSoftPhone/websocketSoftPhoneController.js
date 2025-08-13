({
    // openModal: function (component, event, helper) {
    //     var overlayLib = component.find("overlayLib");
    //     overlayLib.showCustomModal({
    //         header: "Custom LWC Popup",
    //         body: '<c:investorSearchPopup onopenmodal="{!c.openModal}" onclosemodal="{!c.closeModal}"></c:investorSearchPopup>',
    //         showCloseButton: true
    //     });
    // },
    // closeModal: function (component, event, helper) {
    //     var overlayLib = component.find("overlayLib");
    //     overlayLib.notifyClose();
    // },

    init: function (cmp, event, helper) {
        cmp.getEvent('renderPanel').setParams({
            type: 'c:clicktodial'
        }).fire();
        helper.adjustPanelSize(cmp); 
        /*window.setTimeout(() => {
        helper.openUtilityTab(cmp);
    }, 100);*/
    },

    handleApplicationEvent: function (component, event, helper) {
        console.log('event fired');
        
        if (component.get("v.isProcessing")) { return; }
        component.set("v.isProcessing", true);

        var number = event.getParam("number");
        var recordId = event.getParam("recordId");

        var action = component.get("c.getRecordName");
        action.setParams({
            recordId: recordId
        });
        
        action.setCallback(this, function (response) {
            var state = response.getState();
            if (state === "SUCCESS") {
                var recordName = response.getReturnValue();
                console.log('Record Name ---> ' + recordName);
                component.set("v.displayName", recordName);
            }
        });
        $A.enqueueAction(action);
        
        helper.openUtilityTab(component);

        helper.makeClickToDialCall(component, helper, number);
        console.log('event fired');
        component.set("v.isProcessing", false);

    },

    renderPanel: function (component, event, helper) {
        var params = event.getParams();
        helper.renderPanel(component, params);
    },

    makeCall: function (component, event, helper) {
        let isOutgoingCall = component.get('v.isOutgoingCall');
        if(isOutgoingCall) {
            helper.showUserToast("Outgoing call", "You are already in a call.", "warning");
        } else {
            let inputNumber = event.getParam('phoneNumber');
            component.set("v.inputNumber", inputNumber);

            console.log('Number ---> ' + inputNumber);
            if(inputNumber === null || inputNumber === '' || inputNumber === undefined) {

                helper.showUserToast("Empty Number", "Please enter a number to make call", "error");

            } else {
                 // Set states BEFORE making the API call
            //component.set('v.isOutgoingCall', true);
            //component.set("v.showDialer", false);
            //component.set("v.showBreakTimer", false);
                 const currentTime = new Date().toISOString();
                const ringStartTime = component.get("v.ringStartTime");
                let action = component.get("c.insertOutbountCall");
                    action.setParams({
                        callNumber: inputNumber,
                        ringStartTime:currentTime
                    });
                 action.setCallback(this, function(response) {
                        console.log('insertOutbountCall');
                        
                        let state = response.getState();
                        if (state === "SUCCESS") {
                            let callLogId = response.getReturnValue();
                            console.log("insertOutbountCall successfully. Call Log ID:", callLogId);
						
                            //helper.openCallLogPage(component, session);  //Used to nevigate to callLog record page
                            component.set("v.callLogId", callLogId);
                           if (callLogId) {
                                helper.searchNumber(component, inputNumber);
                
                component.set('v.isOutgoingCall', true);
                component.set("v.showDialer", false);
                //component.set("v.showBreakTimer", false); //unable breaktimer               
                                
                
                // Open Inverstor Search Tab
                
                // var overlayLib = component.find("overlayLib");
                // $A.createComponent(
                //     "c:cR_InvestorSearchTab", 
                //     {
                //         // onopenmodal: component.getReference("c.openModal"),
                //         // onclosemodal: component.getReference("c.closeModal")
                //     },
                //     function (modalContent, status) {
                //         if (status === "SUCCESS") {
                //             overlayLib.showCustomModal({
                //                 header: "Investor/Distributer Search",
                //                 body: modalContent,
                //                 showCloseButton: true
                //             });
                //         }
                //     }
                // );

                helper.initializeMedia(component);
                component.set('v.startRing', true);
		//Custom lables added for SIP 25/07/2025
                let userAgent = component.get("v.userAgent");
                let sipPrefix = $A.get("$Label.c.CR_SIP_Prefix");
                let sipDomain = $A.get("$Label.c.CR_SIP_Domain");
                                
                  console.log('SIP preFix: ',sipPrefix);
                  console.log('SIP sipDomain: ',sipDomain);
				//alert("Comin here");
				console.log(`sip:37${callLogId}${inputNumber}@webrtc.kfintech.com`);
                                //`sip:38a07Bg00000HeMSbIAN${inputNumber}@webrtc.kfintech.com`
               const targetURI = JsSIP.URI.parse(`sip:${sipPrefix}${callLogId}${inputNumber}${sipDomain}`);
                //const targetURI = JsSIP.URI.parse(`sip:37${callLogId}${inputNumber}@webrtc.kfintech.com`);//388756198390 8840214664 6397102133 9821953709
               const options = {
                    mediaConstraints: { audio: true }
                };
                let session = userAgent.call(targetURI, options);
                component.set('v.session', session);
                console.log('<-- Make call session Session -->');
                component.set("v.callStatus", "Making outgoing call to -> " + inputNumber);
                // window.open('/lightning/n/Investor_Distributor_Search');
              //helper.openInvestorSearchTab(component, session);
              //helper.openCallCenterCaseRecordTab(component, session);
                          helper.openCallLogPage(component, session);  //Used to nevigate to callLog record page
               
                            }
                        } else {
                          
                            console.error("Failed to insertOutbountCall ", response.getError());
                        }
                    });

                    $A.enqueueAction(action);
            }
        }
        
    },
  

    disconnectOutgoingCall: function (component, event, helper) {
         //Remove beforeunload
       //window.onbeforeunload = null;
     
        //component.set('v.isOutgoingCall', false);
        component.set('v.startRing', false);
        //component.set("v.showDialer", true);
        component.set("v.showDialer", false);
        component.set("v.isInWrapUp", true);  //wrap-up time 
        console.log('Outbound call is disconneted');
        
        
    
  let sipSession = component.get("v.session");
        if (sipSession) {
            
            sipSession.terminate();
            component.set("v.session", null);
            component.set("v.callStatus", "");
        }
         
    },
    // Add this new handler for wrap-up completion
handleWrapUpComplete: function(component, event, helper) {
    // Stop all audio tracks from local audio element
    let localAudio = document.getElementById('localAudio');
    if (localAudio && localAudio.srcObject) {
        let stream = localAudio.srcObject;
        let tracks = stream.getTracks();
        tracks.forEach(track => {
            track.enabled = false;  // Disable first
            track.stop();          // Then stop
            console.log('Track stopped:', track.kind, track.readyState);
        });
        localAudio.srcObject = null;  // Clear the source
    }

    // Stop any stored media stream
    let mediaStream = component.get("v.mediaStream");
    if (mediaStream) {
        mediaStream.getTracks().forEach(track => {
            track.enabled = false;
            track.stop();
        });
        component.set("v.mediaStream", null);
    }
             // Force stop all media devices
    if (navigator.mediaDevices) {
        navigator.mediaDevices.getUserMedia({ audio: true })
            .then(stream => {
                stream.getTracks().forEach(track => {
                    track.enabled = false;
                    track.stop();
                });
            })
            .catch(err => console.log('Error:', err));
    }
                
              /*  let softphoneDialer = component.find("softphoneDialer");
    if (softphoneDialer) {
        // Restore the previous status after wrap-up
        softphoneDialer.restoreStatus();
    }*/
                
     
    console.log('Wrap-up completed');
    component.set("v.isInWrapUp", false);
    component.set("v.showDialer", true);
    
    
     // Clean up existing user agent before reload
   /* let userAgent = component.get('v.userAgent');
    if(userAgent) {
        try {
            userAgent.unregister();
            userAgent.stop();
              
        } catch(e) {
            console.log('Error cleaning up user agent:', e);
        }
        component.set("v.userAgent", null);
    }*/
    
    component.set("v.connectionStatus", "Connecting...");	
    component.set("v.isConnected", true);
    component.set("v.isUserAvailable", true);
                
                 // Reset connection states
    let userSettings = component.get("v.userSettings");
    if (userSettings) {
        //userSettings.ctiUserPreference = 'Unavailable';
        userSettings.ctiUserPreference = 'Available';
        component.set("v.userSettings", userSettings);
                // Initialize new SIP connection
        setTimeout(() => {
             let currentAgent = component.get("v.userAgent");
            let isConnected = currentAgent && currentAgent.isConnected();
			// Set connection status based on actual SIP state
            if (isConnected) {
                component.set("v.connectionStatus", "Connected");
                component.set("v.isConnected", true);
                component.set("v.isUserAvailable", true);
            } else {
                component.set("v.connectionStatus", "Connecting...");
                component.set("v.isConnected", false);
                
                // Only initialize SIP if actually disconnected
                helper.initializeSIP(component, helper);
            } 
                       
        }, 2500); // Short delay to ensure clean initialization
                
    }
    
                setTimeout(()=>{
                // Minimize utility bar after wrap-up
                
                var utilityAPI = component.find("utilitybar");
                if (utilityAPI) {
                utilityAPI.minimizeUtility()
                .then(() => {
                console.log('Utility bar minimized after wrap-up');
            })
                .catch(error => {
                console.error('Failed to minimize utility bar:', error);
            });
            }
            },4000);  
           // Reset the timer for the next 5 minutes for SIP refresh
    component.set("v.sipConnectedSince", Date.now());
    helper.startSipRefreshTimer(component, helper);
},
             
    toggleMute: function (component, event, helper) {
        let session = component.get("v.session");
        let isMuted = component.get("v.isMuted");
        
        if (session) {
            if (!isMuted) {
                // Mute the session
                session.mute();
                component.set("v.isMuted", true);
                helper.showUserToast(
                    "Muted", 
                    "Call has been muted", 
                    "info"
                );
            } else {
                // Unmute the session
                session.unmute();
                component.set("v.isMuted", false);
                helper.showUserToast(
                    "Unmuted", 
                    "Call has been unmuted", 
                    "info"
                );
            }
        }
    },

   /* toggleMute: function (component, event, helper) {
        let isMuted = component.get("v.isMuted");
        component.set("v.isMuted", !isMuted);
        let audioStream = document.getElementById('localAudio');

        if (audioStream) {
            let audioTracks = audioStream.srcObject.getTracks();
            audioTracks.forEach(track => {
                track.enabled = isMuted;
            });
        }
    },*/

    toggleHold: function (component, event, helper) {
    let sipSession = component.get("v.session");
    let isHold = component.get("v.isHold");
        
 if (sipSession) {
        if (!isHold) {
            // Going on hold
            sipSession.hold();
            component.set("v.isHold", true);
             // Now this line will work properly since holdCount is initialized
            let holdCount = component.get("v.holdCount") || 0;
            holdCount++;
            console.log('Count of hold',holdCount);
            component.set("v.holdCount", holdCount);
            
             const holdStartTime = new Date().toISOString();
            
            console.log('Call hold Time: ',holdStartTime);
           // helper.updateHoldTime(component, sipSession, true, holdStartTime, null,holdCount);
            helper.handleAddagentCallLog(component,sipSession,'Hold',holdStartTime);  
                       
            
            helper.showUserToast(
                "Hold", 
                "Call has been put on hold", 
                "info"
            );
        } else {
            // Resuming from hold
            sipSession.unhold();
            component.set("v.isHold", false);
			
             
            const holdEndTime = new Date().toISOString();
            const holdStartTime = component.get("v.holdStartTime");
            const currentHoldCount = component.get("v.holdCount");
            
             //helper.updateHoldTime(component, sipSession, false, holdStartTime, holdEndTime,currentHoldCount);
             helper.handleAddagentCallLog(component,sipSession,'UnHold',holdEndTime);  

            // Ensure audio is properly restored
            setTimeout(() => {
                let stream = sipSession.connection.getRemoteStreams()[0];
                let remoteAudio = document.getElementById('remoteAudio');
                if (stream && remoteAudio) {
                    remoteAudio.srcObject = null; // Clear existing stream
                    remoteAudio.srcObject = stream; // Reassign stream
                    remoteAudio.play().catch(function(error) {
                        console.log("Audio play failed:", error);
                    });
                }
            }, 500);
        
            
            
            helper.showUserToast(
                "Resume", 
                "Call has been resumed", 
                "info"
            );
        }
    }
},
    
   /* toggleHold: function (component, event, helper) {
        let sipSession = component.get("v.session");
        let isHold = component.get("v.isHold");
        if (sipSession) {
            if(!isHold){
                sipSession.hold();
            component.set("v.isHold",true);
                helper.showUserToast(
                "Hold", 
                "Call has been put on hold", 
                "info"
            );
            }
                
            else {
                sipSession.unhold();
                component.set("v.isHold",false);
                helper.showUserToast(
                "Resume", 
                "Call has been resumed", 
                "info"
            );
                
            }
        }
        
    },*/

    acceptIncomingCall: function (component, event, helper) {
         
        let sipSession = component.get("v.session");
      
         //Get ring start time and capture accept time
    //const ringStartTime = component.get("v.ringStartTime");
    //const acceptTime = new Date().toISOString();
    //console.log("Call accepted at:", acceptTime);
        
        const startTalkTime = new Date().toISOString();
        console.log("Start Talk time:", startTalkTime);
        const talkStartTime = component.set("v.talkStartTime",startTalkTime);
	        
        sipSession.answer({
            mediaConstraints: { audio: true, video: false },
        });
        component.set("v.playCallTune", false);
        component.set("v.callStatus", "Incoming call accept : " + component.get("v.incomingCallerIdentity"));

        let callerNumber = sipSession.remote_identity._uri._user;
        console.log('cr call number --> ' + callerNumber);
        let action = component.get("c.updateCRCallLog");
        action.setParams({
            callNumber: callerNumber,
            //ringStartTime: ringStartTime, // NEW parameter
        //acceptTime: acceptTime,         // NEW parameter
            startTalkTime: startTalkTime,
            //callStatus: 'Accepted'
        });
        console.log('work done 1');
        action.setCallback(this, function(response) {
            console.log('work done');
            
            let state = response.getState();
            if (state === "SUCCESS") {
                let callLogId = response.getReturnValue();
                console.log("CR_Call_Log__c updated successfully. Call Log ID:", callLogId);

                if (callLogId) {
                    component.set("v.callLogId", callLogId);
                    console.log('call log id -> ' + component.get("v.callLogId"));
                    
                    // Publish the Call Log ID using LMS
                    // let messageChannel = component.find("messageChannel");
                    // messageChannel.publish({
                    //     callLogId: callLogId
                    // });
                }
            } else {
                console.error("Failed to update CR_Call_Log__c: ", response.getError());
            }
        });

        $A.enqueueAction(action);
        console.log('cr call number done --> ' + callerNumber);

    },
           
 
   disconnectIncomingCall: function (component, event, helper) {
     //Remove beforeunload
       //window.onbeforeunload = null;
       
    console.log('Call ended from the incoming screen 1');
    let sipSession = component.get("v.session");
       
    
    if (sipSession) {
        console.log('Call State on Disconnect:', {
            wasAnswered: component.get("v.callAnswered"),
            talkStartTime: component.get("v.talkStartTime")
        });
        
        // Update final call state before terminating session
       // helper.updateCallEndTimeFinal(component, sipSession);
        helper.stopUpdatingTalkEndTime(component);
        try{
            sipSession.terminate();
        } catch (e) {
            console.error("disconnectIncomingCall:sipSession.terminate(): " + e.message);
        }
        component.set("v.session", null);
        component.set("v.callStatus", "");
       // component.set("v.isInWrapUp", true);
        console.log('Call ended from the incoming screen 2');
    }
    
    // Reset component state
    component.set('v.isIncomingCall', false);
    component.set('v.playCallTune', false);
	component.set("v.showDialer", false);
    //component.set("v.showDialer", true);
    component.set("v.isInWrapUp", true);
    
   
        
     
},


  /* onScriptsLoaded: function (component, event, helper) {
        const action = component.get("c.getUserCTISettings");
        action.setCallback(this, function (response) {
            const state = response.getState();
            if (state === "SUCCESS") {
              
            
              response.getReturnValue().ctiUserPreference = response.getReturnValue().ctiUserPreference? response.getReturnValue().ctiUserPreference : 'Available';
                component.set("v.userSettings", response.getReturnValue());
                console.log('JsSIP library loaded successfully');
               let avaibility = response.getReturnValue().ctiUserPreference;
                component.set("v.showDialer", true);
                //component.set("v.isUserAvailable", false);
                //component.set("v.isUserAvailable", true);
                 //component.set("v.connectionStatus", "Connecting...");
                //component.set("v.isConnected", false);
               //component.set("v.isUserAvailable", false);
                helper.openUtilityTab(component);

                //if(savedStatus === 'Available'){
                    
                   //setTimeout(() => {
                        helper.initializeSIP(component, helper);
                    //}, 1000);
                //}
            
                //else {
                   // component.set("v.isUserAvailable", false);
                    //component.set("v.connectionStatus", "Not Connected");
                    //component.set("v.isConnected", false);
                //}
                
        
            } else {
                // console.error("Failed to retrieve user settings: ", response.getError());
                helper.showUserToast(
                    "Connection failed", 
                    "Failed to retrieve user settings: " + response.getError(), 
                    "error"
                );
            }
        });
        $A.enqueueAction(action);
    },*/
		
   onScriptsLoaded: function(component, event, helper) {
   // Reset the timer for the next 5 minutes
    component.set("v.sipConnectedSince", Date.now());
    helper.startSipRefreshTimer(component, helper);
       
 helper.initializeBreakSync(component, helper);
      // helper.checkBreakState(component,helper);
     
   let storedState = sessionStorage.getItem('softphoneState');
    if (storedState) {
        
        let state = JSON.parse(storedState);
        // Apply the stored state before initializing
        helper.applyStoredState(component, state);
        
    }
       
    // Continue with normal initialization
    const action = component.get("c.getUserCTISettings");
    action.setCallback(this, function(response) {
        const state = response.getState();
        if (state === "SUCCESS") {
            let userSettings = response.getReturnValue();
            userSettings.ctiUserPreference = userSettings.ctiUserPreference || 'Available';
            component.set("v.userSettings", userSettings);
              if (!storedState) {
                // Only set default states if there's no stored state
                component.set("v.showDialer", true);
                component.set("v.isUserAvailable", true);
                component.set("v.connectionStatus", "Connecting...");
            }
            
             let currentAgent = component.get("v.userAgent");
            let isConnected = currentAgent && currentAgent.isConnected();
			// Set connection status based on actual SIP state
            if (!isConnected) {
                helper.initializeSIP(component, helper);
            } 
             //Set sipConnectedSince if agent is available and connected but timer not started
            if (component.get("v.isUserAvailable") && component.get("v.isConnected") && !component.get("v.sipConnectedSince")) {
                component.set("v.sipConnectedSince", Date.now());
                helper.startSipRefreshTimer(component, helper);
            }
            
            helper.openUtilityTab(component);
            console.log('=== SOFTPHONE INITIALIZATION COMPLETED ===');
        }
    });
    $A.enqueueAction(action);
},
       


// NEW METHOD: Add cleanup
  onDestroy: function(component, event, helper) {
    helper.cleanup(component);
},          
    
    onChangeUserStatus: function(component, event, helper) {
        let status = event.getParam('status');
        
        let userAgent = component.get('v.userAgent');
        let userSetting = component.get("v.userSettings");
        console.log('Status:', status);
        
        
        if(status === 'Available' || status === 'Outbound') {
            console.log('InAvailable');
            component.set("v.sipConnectedSince", Date.now());
            let sipstart = component.get('v.sipConnectedSince');
            console.log('sipstart',sipstart);
            helper.startSipRefreshTimer(component, helper);
            
            component.set("v.breakElapsedTime", 0);
            component.set("v.morningBreakElapsedTime", 0);
            component.set("v.eveningBreakElapsedTime", 0);
            helper.updateComponentState(component, {
                showDialer: true,
                showBreakTimer: false,
                showMorningBreakTimer: false,
                showEveningBreakTimer: false,
                ShowBusy: false
            });
            // Always start with Connecting status
            component.set("v.connectionStatus", "Connecting...");
            component.set("v.isUserAvailable", true); 
            
            
            console.log("Updating Available after the breaks ended");
            
            // Initialize new SIP connection
            //const action = component.get("c.updateUserCTISettings");
            let userDetails = component.get("v.userSettings");
            console.log("userDetails: ",userDetails);
            let currentAgent = component.get("v.userAgent");
            component.set("v.userSettings", userSetting);
            let isConnected = currentAgent && currentAgent.isConnected();
			// Set connection status based on actual SIP state
            if (isConnected) {
                component.set("v.connectionStatus", "Connected");
                component.set("v.isConnected", true);
                component.set("v.isUserAvailable", true);
            } else {
                component.set("v.connectionStatus", "Connecting...");
                component.set("v.isConnected", false);
                
                // Only initialize SIP if actually disconnected
                helper.initializeSIP(component, helper);
            }
            
        } 
        else if(status === 'Break'){
            
             component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
            //helper.startBreak(component, 'Break', status);
            let breakStartTime = new Date().getTime(); // Current timestamp
            component.set("v.breakStartTime", breakStartTime);
            
            component.set("v.breakElapsedTime", 0);
            component.set("v.morningBreakElapsedTime", 0);
            component.set("v.eveningBreakElapsedTime", 0);
            
            helper.updateComponentState(component, {
                showDialer: false,
                showBreakTimer: true
            });
            console.log('Changing status to break:', status);
            component.set("v.showBreakTimer", true);
            component.set("v.showDialer", false);
            // Update user settings for break
            let userDetails = component.get("v.userSettings");
            
            console.log("userDetails: ",userDetails);
            let currentAgent = component.get("v.userAgent");
            let isConnected = currentAgent && currentAgent.isConnected();
            component.set("v.userSettings", userSetting);
            // Set connection status based on actual SIP state
            if (isConnected) {
                component.set("v.connectionStatus", "Connected");
                component.set("v.isConnected", true);
                component.set("v.isUserAvailable", true);
            } else {
                component.set("v.connectionStatus", "Connecting...");
                component.set("v.isConnected", false);
                
                // Only initialize SIP if actually disconnected
                helper.initializeSIP(component, helper);
            }
            helper.showUserToast(
                "Break Started",
                `You are now on ${status}`,
                "info"
            );
            
        }
            else if(status === 'Short Break - Morning'){
                 component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
                //helper.startBreak(component, 'MorningBreak', status);
                let morningBreakStartTime = new Date().getTime();
                component.set("v.morningBreakStartTime", morningBreakStartTime);
                component.set("v.breakElapsedTime", 0);
                component.set("v.morningBreakElapsedTime", 0);
                component.set("v.eveningBreakElapsedTime", 0);
                helper.updateComponentState(component, {
                    showDialer: false,
                    showMorningBreakTimer: true
                });
                console.log('Changing status to morning short break:', status);
                component.set("v.showMorningBreakTimer", true);
                component.set("v.showDialer", false);
                let userDetails = component.get("v.userSettings");
                let currentAgent = component.get("v.userAgent");
                let isConnected = currentAgent && currentAgent.isConnected();
                component.set("v.userSettings", userSetting);
                // Set connection status based on actual SIP state
                if (isConnected) {
                    component.set("v.connectionStatus", "Connected");
                    component.set("v.isConnected", true);
                    component.set("v.isUserAvailable", true);
                } else {
                    component.set("v.connectionStatus", "Connecting...");
                    component.set("v.isConnected", false);
                    
                    // Only initialize SIP if actually disconnected
                    helper.initializeSIP(component, helper);
                }
                helper.showUserToast(
                    "Break Started",
                    `You are now on ${status}`,
                    "info"
                );
                
                
            }
                else if(status === 'Short Break - Evening'){
                     component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
                    //helper.startBreak(component, 'EveningBreak', status);
                    let eveningBreakStartTime = new Date().getTime();
                    component.set("v.eveningBreakStartTime", eveningBreakStartTime);
                    component.set("v.breakElapsedTime", 0);
                    component.set("v.morningBreakElapsedTime", 0);
                    component.set("v.eveningBreakElapsedTime", 0);
                    helper.updateComponentState(component, {
                        showDialer: false,
                        showEveningBreakTimer: true
                    });
                    console.log('Changing status to Evening short break:', status);
                    component.set("v.showEveningBreakTimer", true);
                    component.set("v.showDialer", false);
                    //component.set("v.connectionStatus", "Connected");
                    //component.set("v.isConnected", true);
                    //component.set("v.isUserAvailable", true);//added for agent 
                    
                    //userSetting.ctiUserPreference = 'Available';
                    let userDetails = component.get("v.userSettings");
                     let currentAgent = component.get("v.userAgent");
                    let isConnected = currentAgent && currentAgent.isConnected();
                    // Set connection status based on actual SIP state
                    if (isConnected) {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        component.set("v.isUserAvailable", true);
                    } else {
                        component.set("v.connectionStatus", "Connecting...");
                        component.set("v.isConnected", false);
                        
                        // Only initialize SIP if actually disconnected
                        helper.initializeSIP(component, helper);
                    } 
                    helper.showUserToast(
                                "Break Started",
                                `You are now on ${status}`,
                                "info"
                            );
                    
                }
                    else if(status === 'Busy'){
                         component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
                        component.set("v.breakElapsedTime", 0);
                        component.set("v.morningBreakElapsedTime", 0);
                        component.set("v.eveningBreakElapsedTime", 0);
                        helper.updateComponentState(component, {
                            ShowBusy: true,
                            showDialer: false
                        });
                        component.set("v.ShowBusy", true);
                        component.set("v.showDialer", false);
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        component.set("v.isUserAvailable", true);//added for agent 
                        
                        userSetting.ctiUserPreference = 'Available'; 
                        let userDetails = component.get("v.userSettings");
                        let currentAgent = component.get("v.userAgent");
                        let isConnected = currentAgent && currentAgent.isConnected();
                        // Set connection status based on actual SIP state
                        if (isConnected) {
                            component.set("v.connectionStatus", "Connected");
                            component.set("v.isConnected", true);
                            component.set("v.isUserAvailable", true);
                        } else {
                            component.set("v.connectionStatus", "Connecting...");
                            component.set("v.isConnected", false);
                            
                            // Only initialize SIP if actually disconnected
                            helper.initializeSIP(component, helper);
                        } 
                        
                        
                        
                        
                        const action = component.get("c.updateAgentExtensionStatus");
                        
                        action.setParams({
                            statusCode: "2", 
                            agentId:userDetails.ctiPort, 
                            serviceId: "26" 
                        });
                        helper.showUserToast(
                            "Break Started",
                            `You are now on ${status}`,
                            "info"
                        );
                        
                    }
                        else if(status === 'Outbound') {
                             component.set("v.showSipRefresh", false);
          					  helper.clearSipRefreshTimer(component);
                            // Set initial connecting status immediately
                            component.set("v.connectionStatus", "Connecting...");
                            component.set("v.isUserAvailable", true); 
                            component.set("v.showDialer", true);
                            
                            // Store status in sessionStorage
                            //sessionStorage.setItem('softphoneStatus', 'Outbound');
                            
                            // Broadcast status to other tabs
                            /* const channel = component.get('v.messageChannel');
    if (channel) {
        channel.postMessage({
            type: 'breakUpdate',
            breakType: 'Outbound',
            timestamp: new Date().getTime()
        });
    }*/
                   
                   let userDetails = component.get("v.userSettings");
                   console.log("userDetails: ", userDetails);
                   
                  
                           }
                               
                            else {
                                 component.set("v.showSipRefresh", false);
                					helper.clearSipRefreshTimer(component);
                                // Handle offline status
                                userSetting.ctiUserPreference = 'Unavailable';
                                let userDetails = component.get("v.userSettings");
                                if (userAgent) {
                                            userAgent.unregister();
                                            userAgent.stop();
                                        }
                                        
                                        component.set("v.userAgent", null);
                                        component.set("v.userSettings", userSetting);
                                        component.set("v.isUserAvailable", false);
                                        component.set("v.connectionStatus", "Not Connected");
                                        component.set("v.isConnected", false);
                                        helper.showUserToast(
                                            "Status Changed",
                                            "User status changed to Unavailable",
                                            "info"
                                        );
                            }
        
    },
        
    handleSipRefresh: function(component, event, helper) {
    console.log('refresh click');
    // Always hide the refresh popup and show the dialer
    component.set("v.showSipRefresh", false);
    component.set("v.showDialer", true);

    // Reset the SIP connection
    helper.initializeSIP(component, helper);

    // Reset the timer for the next 5 minutes
    component.set("v.sipConnectedSince", Date.now());
    helper.startSipRefreshTimer(component, helper);
},
         // Clean up on destroy
    onDestroy: function(component, event, helper) {
        helper.clearSipRefreshTimer(component);
        helper.cleanup(component);
    },
        

  handleEndBreak: function(component, event, helper) {
    try {
        console.log('Ending break and setting status to Available');
      
        helper.clearStoredState(component);
        helper.broadcastBreakEnd(component,'LunchBreak');
        // Handle break end for current tab
         

        
         // Broadcast to other tabs
        let channel = component.get('v.messageChannel');
        if (channel) {
            channel.postMessage({
                breakType: 'LunchBreak'
            });
        }
        
         helper.updateComponentState(component, {
            showDialer: true,
            showBreakTimer: false,
            showMorningBreakTimer: false,
            showEveningBreakTimer: false,
            ShowBusy: false,
            isUserAvailable: true,
            connectionStatus: "Connecting..."
        });
         //helper.handleEndBreak(component, event, helper);
        // Reset break UI states
        component.set("v.showBreakTimer", false);
        component.set("v.showDialer", true);
        
        component.set("v.connectionStatus", "Connecting...");
        component.set("v.isUserAvailable", true);
        
        // Set connection state immediately
        //component.set("v.connectionStatus", "Connected");
        //component.set("v.isConnected", true);
        //component.set("v.isUserAvailable", true);
        
        // Update user settings
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    // Update dialer status
                   /* let softphoneDialer = component.find("softphoneDialer");
                    if (softphoneDialer) {
                        softphoneDialer.setStatus('Available');
                    }*/
                    
                     setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
              
                    
                    // Check existing connection
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in handleEndBreak:', error);
        helper.showUserToast(
            "Error",
            "Failed to end break properly: " + error.message,
            "error"
        );
    }
        setTimeout(()=>{
                   // Minimize utility bar after wrap-up
             
            var utilityAPI = component.find("utilitybar");
            if (utilityAPI) {
                utilityAPI.minimizeUtility()
                    .then(() => {
                        console.log('Utility bar minimized after wrap-up');
                    })
                    .catch(error => {
                        console.error('Failed to minimize utility bar:', error);
                    });
            }
            },2000); 
                       
},

handlemorningEndBreak: function(component, event, helper) {
    try {
        console.log('Ending morning break and setting status to Available');
        
        helper.clearStoredState();
        helper.broadcastBreakEnd(component, 'MorningBreak');
         // Handle break end for current tab
       helper.forceMorningBreakEnd(component);
        // helper.clearBreakState(component, 'MorningBreak');
        
        // Broadcast to other tabs
        let channel = component.get('v.messageChannel');
        if (channel) {
            channel.postMessage({
                breakType: 'MorningBreak'
            });
        }
        
        // Update component state
        helper.updateComponentState(component, {
            showDialer: true,
            showBreakTimer: false,
            showMorningBreakTimer: false,
            showEveningBreakTimer: false,
            ShowBusy: false,
            isUserAvailable: true,
            connectionStatus: "Connecting..."
        });
         // Broadcast break end to other tabs
            
        
        component.set("v.showMorningBreakTimer", false);
        component.set("v.showDialer", true);
        
        component.set("v.connectionStatus", "Connecting...");
        component.set("v.isUserAvailable", true);
        
        // Set connection state immediately
        //component.set("v.connectionStatus", "Connected");
        //component.set("v.isConnected", true);
        //component.set("v.isUserAvailable", true);
        
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    /*let softphoneDialer = component.find("softphoneDialer");
                    if (softphoneDialer) {
                        softphoneDialer.setStatus('Available');
                    }*/
                    
                    setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
                    
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in handlemorningEndBreak:', error);
        helper.showUserToast(
            "Error",
            "Failed to end morning break properly: " + error.message,
            "error"
        );
    }
       setTimeout(()=>{
                   // Minimize utility bar after wrap-up
             
            var utilityAPI = component.find("utilitybar");
            if (utilityAPI) {
                utilityAPI.minimizeUtility()
                    .then(() => {
                        console.log('Utility bar minimized after wrap-up');
                    })
                    .catch(error => {
                        console.error('Failed to minimize utility bar:', error);
                    });
            }
            },2000); 
    
},

handleEveningEndBreak: function(component, event, helper) {
    try {
        console.log('Ending evening break and setting status to Available');
        
        helper.clearStoredState();
		helper.broadcastBreakEnd(component, 'EveningBreak');  
          // Handle break end for current tab
         helper.forceEveningBreakEnd(component);
        // Update component state
        helper.updateComponentState(component, {
            showDialer: true,
            showBreakTimer: false,
            showMorningBreakTimer: false,
            showEveningBreakTimer: false,
            ShowBusy: false,
            isUserAvailable: true,
            connectionStatus: "Connecting..."
        });
        
          // Broadcast break end to other tabs
            
        
        component.set("v.showEveningBreakTimer", false);
        component.set("v.showDialer", true);
        
        component.set("v.connectionStatus", "Connecting...");
        component.set("v.isUserAvailable", true);
        
        // Set connection state immediately
        //component.set("v.connectionStatus", "Connected");
        //component.set("v.isConnected", true);
        //component.set("v.isUserAvailable", true);
        
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    /*let softphoneDialer = component.find("softphoneDialer");
                    if (softphoneDialer) {
                        softphoneDialer.setStatus('Available');
                    }*/
                    
                     setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
                    
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in handleEveningEndBreak:', error);
        helper.showUserToast(
            "Error",
            "Failed to end evening break properly: " + error.message,
            "error"
        );
    }
     setTimeout(()=>{
                   // Minimize utility bar after wrap-up
             
            var utilityAPI = component.find("utilitybar");
            if (utilityAPI) {
                utilityAPI.minimizeUtility()
                    .then(() => {
                        console.log('Utility bar minimized after wrap-up');
                    })
                    .catch(error => {
                        console.error('Failed to minimize utility bar:', error);
                    });
            }
            },2000); 
                 
},
    
    handleEndBusy: function(component, event, helper) {
    try {
        console.log('Ending evening break and setting status to Available');
       
        helper.clearStoredState();
        // Broadcast break end to other tabs
            helper.broadcastBreakEnd(component, 'BusyStatus');
          // Handle break end for current tab
       helper.forceBusyStatusEnd(component);
        // Update component state
        helper.updateComponentState(component, {
            showDialer: true,
            showBreakTimer: false,
            showMorningBreakTimer: false,
            showEveningBreakTimer: false,
            ShowBusy: false,
            isUserAvailable: true,
            connectionStatus: "Connecting..."
        });
         
        
        component.set("v.ShowBusy", false);
        component.set("v.showDialer", true);
        
          component.set("v.connectionStatus", "Connecting...");
        component.set("v.isUserAvailable", true);
        
        // Set connection state immediately
        //component.set("v.connectionStatus", "Connected");
        component.set("v.isConnected", true);
        component.set("v.isUserAvailable", true);
        
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    /*let softphoneDialer = component.find("softphoneDialer");
                    if (softphoneDialer) {
                        softphoneDialer.setStatus('Available');
                    }*/
                     setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in handleEveningEndBreak:', error);
        helper.showUserToast(
            "Error",
            "Failed to end evening break properly: " + error.message,
            "error"
        );
    }
                          setTimeout(()=>{
                   // Minimize utility bar after wrap-up
             
            var utilityAPI = component.find("utilitybar");
            if (utilityAPI) {
                utilityAPI.minimizeUtility()
                    .then(() => {
                        console.log('Utility bar minimized after wrap-up');
                    })
                    .catch(error => {
                        console.error('Failed to minimize utility bar:', error);
                    });
            }
            },2000); 
        
}       
   
})